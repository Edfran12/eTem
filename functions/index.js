const admin = require('firebase-admin');
const { onRequest } = require('firebase-functions/v2/https');

admin.initializeApp();
const db = admin.firestore();

const ASAAS_SANDBOX_BASE = 'https://api-sandbox.asaas.com/v3';
const ASAAS_PROD_BASE = 'https://api.asaas.com/v3';

function parsePriceToCents(rawPrice) {
  if (typeof rawPrice === 'number' && Number.isFinite(rawPrice)) {
    return Math.max(0, Math.round(rawPrice * 100));
  }
  const str = String(rawPrice || '').trim().replace(/[^0-9,.]/g, '');
  if (!str) return 0;
  let normalized = str;
  if (normalized.includes(',')) {
    normalized = normalized.replace(/\./g, '').replace(',', '.');
  } else if ((normalized.match(/\./g) || []).length > 1) {
    normalized = normalized.replace(/\./g, '');
  }
  const num = Number.parseFloat(normalized);
  return Number.isFinite(num) && num > 0 ? Math.round(num * 100) : 0;
}

function formatDueDate(daysFromNow) {
  const dt = new Date();
  dt.setDate(dt.getDate() + daysFromNow);
  const y = dt.getFullYear();
  const m = String(dt.getMonth() + 1).padLeft
    ? String(dt.getMonth() + 1).padStart(2, '0')
    : String(dt.getMonth() + 1).padStart(2, '0');
  const d = String(dt.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function mapAsaasStatus(asaasStatus) {
  const status = String(asaasStatus || '').toUpperCase();
  if (
    status === 'RECEIVED' ||
    status === 'CONFIRMED' ||
    status === 'RECEIVED_IN_CASH'
  ) {
    return 'confirmed';
  }
  if (status === 'OVERDUE') return 'expired';
  if (
    status === 'REFUNDED' ||
    status === 'REFUND_REQUESTED' ||
    status === 'CHARGEBACK_REQUESTED' ||
    status === 'CHARGEBACK_DISPUTE' ||
    status === 'DELETED'
  ) {
    return 'canceled';
  }
  return 'awaiting_payment';
}

async function verifyBearerUser(req) {
  const authHeader = req.get('authorization') || '';
  if (!authHeader.startsWith('Bearer ')) {
    throw Object.assign(new Error('Token de autenticação ausente.'), {
      statusCode: 401,
    });
  }
  const token = authHeader.slice('Bearer '.length).trim();
  return admin.auth().verifyIdToken(token);
}

/**
 * Resolve a conexão Asaas da empresa (`storePaymentConfigs/{storeOwnerUid}`).
 * Por padrão todas as lojas usam Asaas Sandbox (secret ASAAS_DEFAULT_SANDBOX_KEY)
 * até que o lojista conecte sua própria chave API Asaas.
 */
async function resolveStoreAsaasConnection(storeOwnerUid) {
  const snap = await db
    .collection('storePaymentConfigs')
    .doc(storeOwnerUid)
    .get();
  const data = snap.exists ? snap.data() || {} : {};
  const customKey = String(data.apiKey || '').trim();
  const environment =
    data.environment === 'production' && customKey ? 'production' : 'sandbox';
  const apiKey = customKey || String(process.env.ASAAS_DEFAULT_SANDBOX_KEY || '').trim();
  const baseUrl =
    environment === 'production' ? ASAAS_PROD_BASE : ASAAS_SANDBOX_BASE;

  if (!apiKey) {
    throw Object.assign(
      new Error(
        'Chave API Asaas não configurada no servidor (ASAAS_DEFAULT_SANDBOX_KEY).',
      ),
      { statusCode: 503 },
    );
  }

  return {
    provider: 'asaas',
    environment,
    apiKey,
    baseUrl,
    usingDefaultSandbox: !customKey,
  };
}

async function asaasRequest(conn, path, { method = 'GET', body } = {}) {
  const resp = await fetch(`${conn.baseUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      access_token: conn.apiKey,
      'User-Agent': 'eTem-Marketplace/1.0',
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  const data = await resp.json().catch(() => ({}));
  if (!resp.ok) {
    const firstErr =
      (Array.isArray(data.errors) && data.errors[0]?.description) ||
      data.message ||
      `Erro Asaas (${resp.status})`;
    throw Object.assign(new Error(firstErr), { statusCode: 502 });
  }
  return data;
}

async function findOrCreateAsaasCustomer(conn, { name, email, cpf }) {
  const search = await asaasRequest(
    conn,
    `/customers?cpfCnpj=${encodeURIComponent(cpf)}&limit=1`,
  );
  if (Array.isArray(search.data) && search.data.length > 0 && search.data[0].id) {
    return search.data[0].id;
  }
  const created = await asaasRequest(conn, '/customers', {
    method: 'POST',
    body: {
      name: name || 'Cliente eTem',
      email,
      cpfCnpj: cpf,
      notificationDisabled: true,
    },
  });
  return created.id;
}

async function applyVerifiedPaymentStatus({
  orderId,
  chargeId,
  asaasStatus,
  paidValueReais,
  eventKey,
  source,
}) {
  const nextPaymentStatus = mapAsaasStatus(asaasStatus);
  const paidCents = Math.round(Number(paidValueReais || 0) * 100);
  const orderRef = db.collection('orders').doc(orderId);

  let updatedOrder = null;
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(orderRef);
    if (!snap.exists) return;
    const order = snap.data();

    if (String(order.charge?.chargeId || '') !== String(chargeId)) return;
    if (
      nextPaymentStatus === 'confirmed' &&
      paidCents > 0 &&
      Number(order.totalCents || 0) !== paidCents
    ) {
      return;
    }

    const processed = Array.isArray(order.processedWebhookEvents)
      ? order.processedWebhookEvents
      : [];
    if (eventKey && processed.includes(eventKey)) {
      updatedOrder = order;
      return;
    }

    const currentPaymentStatus = String(
      order.paymentStatus || 'awaiting_payment',
    );
    if (
      currentPaymentStatus === 'confirmed' &&
      (nextPaymentStatus === 'awaiting_payment' ||
        nextPaymentStatus === 'expired')
    ) {
      updatedOrder = order;
      return;
    }

    if (currentPaymentStatus === nextPaymentStatus) {
      updatedOrder = order;
      return;
    }

    const nowIso = new Date().toISOString();
    const historyEntry = {
      kind: 'payment',
      fromStatus: currentPaymentStatus,
      toStatus: nextPaymentStatus,
      source,
      note: `Asaas: ${asaasStatus}.`,
      at: nowIso,
    };

    const updates = {
      paymentStatus: nextPaymentStatus,
      statusHistory: admin.firestore.FieldValue.arrayUnion(historyEntry),
      updatedAt: nowIso,
    };
    if (eventKey) {
      updates.processedWebhookEvents = admin.firestore.FieldValue.arrayUnion(
        eventKey,
      );
    }

    tx.update(orderRef, updates);
    updatedOrder = {
      ...order,
      paymentStatus: nextPaymentStatus,
      statusHistory: [...(order.statusHistory || []), historyEntry],
      updatedAt: nowIso,
    };
  });

  return updatedOrder;
}

/**
 * Cria um pedido separado para UM estabelecimento e gera a cobrança Pix ou
 * Boleto via Asaas (usando a conexão própria da empresa ou Asaas Sandbox padrão).
 */
exports.createOrderCheckout = onRequest(
  {
    region: 'us-central1',
    cors: true,
    secrets: ['ASAAS_DEFAULT_SANDBOX_KEY'],
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).json({ error: 'Método não permitido.' });
      return;
    }

    try {
      const decodedUser = await verifyBearerUser(req);
      const customerUid = decodedUser.uid;
      const body = req.body || {};

      const idempotencyKey = String(
        req.get('x-idempotency-key') || body.idempotencyKey || '',
      ).trim();
      if (!idempotencyKey) {
        res.status(400).json({ error: 'Chave de idempotência obrigatória.' });
        return;
      }

      const storeOwnerUid = String(body.storeOwnerUid || '').trim();
      const fulfillmentType =
        body.fulfillmentType === 'delivery' ? 'delivery' : 'pickup';
      const paymentMethod = body.paymentMethod === 'boleto' ? 'boleto' : 'pix';
      const requestedItems = Array.isArray(body.items) ? body.items : [];
      const payer = body.payer || {};
      const payerName = String(payer.name || decodedUser.name || '').trim();
      const payerEmail = String(payer.email || decodedUser.email || '').trim();
      const payerCpf = String(payer.cpf || '').replace(/\D/g, '');

      if (!storeOwnerUid || requestedItems.length === 0) {
        res.status(400).json({
          error: 'Informe a loja e ao menos um produto válido.',
        });
        return;
      }
      if (!payerEmail || payerCpf.length !== 11) {
        res.status(400).json({
          error:
            'Informe um e-mail e um CPF válidos (11 dígitos) para gerar a cobrança.',
        });
        return;
      }

      // 1. Idempotência: retorna pedido existente sem duplicar cobrança
      const existingSnap = await db
        .collection('orders')
        .where('customerUid', '==', customerUid)
        .where('idempotencyKey', '==', idempotencyKey)
        .limit(1)
        .get();
      if (!existingSnap.empty) {
        const existingDoc = existingSnap.docs[0];
        res.status(200).json({
          orderId: existingDoc.id,
          order: existingDoc.data(),
        });
        return;
      }

      // 2. Validação da loja e regras de recebimento no servidor
      const storeSnap = await db
        .collection('storeProfiles')
        .doc(storeOwnerUid)
        .get();
      const storeData = storeSnap.exists ? storeSnap.data() : {};
      const allowPickup = storeData.allowPickup !== false;
      const allowDelivery = storeData.allowDelivery === true;

      if (fulfillmentType === 'pickup' && !allowPickup) {
        res.status(400).json({
          error: 'Este estabelecimento não disponibiliza retirada na loja.',
        });
        return;
      }
      if (fulfillmentType === 'delivery' && !allowDelivery) {
        res.status(400).json({
          error: 'Este estabelecimento não disponibiliza entrega.',
        });
        return;
      }

      const deliveryAddress =
        fulfillmentType === 'delivery' ? body.deliveryAddress || null : null;
      if (
        fulfillmentType === 'delivery' &&
        (!deliveryAddress ||
          !String(deliveryAddress.street || '').trim() ||
          !String(deliveryAddress.city || '').trim() ||
          !String(deliveryAddress.postalCode || '').trim())
      ) {
        res.status(400).json({
          error: 'Informe um endereço completo para entrega.',
        });
        return;
      }

      // 3. Recálculo oficial de preços a partir de storeProducts
      const validatedItems = [];
      let subtotalCents = 0;

      for (const rawItem of requestedItems) {
        const productId = String(rawItem.productId || '').trim();
        const quantity = Math.min(
          99,
          Math.max(1, Number.parseInt(rawItem.quantity, 10) || 1),
        );
        if (!productId) {
          res.status(400).json({ error: 'Produto inválido no pedido.' });
          return;
        }
        const productSnap = await db
          .collection('storeProducts')
          .doc(productId)
          .get();
        if (!productSnap.exists) {
          res.status(404).json({
            error: `Produto ${productId} não encontrado ou indisponível.`,
          });
          return;
        }
        const p = productSnap.data();
        if (p.published !== true) {
          res.status(400).json({
            error: `O produto "${p.name || productId}" não está mais disponível.`,
          });
          return;
        }
        if (String(p.ownerUid || '').trim() !== storeOwnerUid) {
          res.status(400).json({
            error:
              'Todos os itens de um pedido devem pertencer ao mesmo estabelecimento.',
          });
          return;
        }
        const unitPriceCents = parsePriceToCents(p.price);
        if (unitPriceCents <= 0) {
          res.status(400).json({
            error: `Preço inválido para o produto "${p.name || productId}".`,
          });
          return;
        }
        const itemSubtotal = unitPriceCents * quantity;
        subtotalCents += itemSubtotal;
        validatedItems.push({
          productId,
          name: String(p.name || 'Produto'),
          imageUrl: String(p.imageUrl || ''),
          unitPriceCents,
          quantity,
          subtotalCents: itemSubtotal,
        });
      }

      const deliveryFeeCents =
        fulfillmentType === 'delivery'
          ? Math.max(0, Math.round(Number(storeData.deliveryFee || 0) * 100))
          : 0;
      const totalCents = subtotalCents + deliveryFeeCents;
      const totalAmountReais = Number((totalCents / 100).toFixed(2));

      // 4. Resolve conexão Asaas da empresa (ou Sandbox padrão) e gera cobrança real
      const asaasConn = await resolveStoreAsaasConnection(storeOwnerUid);
      const asaasCustomerId = await findOrCreateAsaasCustomer(asaasConn, {
        name: payerName,
        email: payerEmail,
        cpf: payerCpf,
      });

      const orderRef = db.collection('orders').doc();
      const orderId = orderRef.id;
      const orderNumber = `#${orderId.slice(0, 6).toUpperCase()}`;
      const dueDate = formatDueDate(paymentMethod === 'boleto' ? 3 : 1);

      const asaasPayment = await asaasRequest(asaasConn, '/payments', {
        method: 'POST',
        body: {
          customer: asaasCustomerId,
          billingType: paymentMethod === 'boleto' ? 'BOLETO' : 'PIX',
          value: totalAmountReais,
          dueDate,
          description: `Pedido ${orderNumber} - ${storeData.name || body.storeName || 'Loja eTem'}`,
          externalReference: orderId,
        },
      });

      let qrCodePayload = '';
      let qrCodeBase64 = '';
      let boletoDigitableLine = '';
      const boletoPdfUrl = String(asaasPayment.bankSlipUrl || '');
      let expiresAt = dueDate ? `${dueDate}T23:59:59.000Z` : null;

      if (paymentMethod === 'pix') {
        const pixData = await asaasRequest(
          asaasConn,
          `/payments/${asaasPayment.id}/pixQrCode`,
        );
        qrCodePayload = String(pixData.payload || '');
        qrCodeBase64 = String(pixData.encodedImage || '');
        if (pixData.expirationDate) {
          expiresAt = String(pixData.expirationDate);
        }
      } else {
        try {
          const boletoInfo = await asaasRequest(
            asaasConn,
            `/payments/${asaasPayment.id}/identificationField`,
          );
          boletoDigitableLine = String(boletoInfo.identificationField || '');
        } catch (_) {
          boletoDigitableLine = '';
        }
      }

      const nowIso = new Date().toISOString();
      const storeAddress = [
        storeData.address,
        storeData.neighborhood,
        storeData.city,
        storeData.postalCode ? `CEP ${storeData.postalCode}` : '',
      ]
        .filter((part) => String(part || '').trim().length > 0)
        .join(', ');

      const orderPayload = {
        orderNumber,
        idempotencyKey,
        customerUid,
        customerName: payerName,
        customerEmail: payerEmail,
        storeOwnerUid,
        storeName: String(storeData.name || body.storeName || 'Loja local'),
        storeAddress,
        storePhone: String(storeData.phone || ''),
        storeLogoUrl: String(storeData.logoUrl || ''),
        items: validatedItems,
        subtotalCents,
        deliveryFeeCents,
        totalCents,
        fulfillmentType,
        pickupInstructions: String(storeData.pickupInstructions || ''),
        ...(deliveryAddress ? { deliveryAddress } : {}),
        paymentMethod,
        paymentStatus: 'awaiting_payment',
        operationalStatus: 'received',
        charge: {
          provider: `asaas_${asaasConn.environment}`,
          chargeId: String(asaasPayment.id),
          amountCents: totalCents,
          qrCodePayload,
          qrCodeBase64,
          boletoDigitableLine,
          boletoPdfUrl,
          expiresAt,
        },
        processedWebhookEvents: [],
        statusHistory: [
          {
            kind: 'payment',
            fromStatus: '',
            toStatus: 'awaiting_payment',
            source: 'checkout',
            note: `Cobrança ${paymentMethod.toUpperCase()} gerada no Asaas (${asaasConn.environment}) #${asaasPayment.id}.`,
            at: nowIso,
          },
          {
            kind: 'operational',
            fromStatus: '',
            toStatus: 'received',
            source: 'checkout',
            note: 'Pedido criado e aguardando confirmação de pagamento.',
            at: nowIso,
          },
        ],
        createdAt: nowIso,
        updatedAt: nowIso,
      };

      await orderRef.set(orderPayload);

      res.status(201).json({
        orderId,
        order: orderPayload,
      });
    } catch (error) {
      const status = error.statusCode || 500;
      res.status(status).json({
        error: error.message || 'Erro interno ao processar o checkout.',
      });
    }
  },
);

/**
 * Webhook oficial do Asaas para confirmação segura e idempotente de pagamentos
 * Pix e Boleto (incluindo compensação tardia).
 */
exports.paymentWebhook = onRequest(
  {
    region: 'us-central1',
    secrets: ['ASAAS_DEFAULT_SANDBOX_KEY', 'ASAAS_WEBHOOK_TOKEN'],
  },
  async (req, res) => {
    try {
      const expectedToken = String(process.env.ASAAS_WEBHOOK_TOKEN || '').trim();
      if (expectedToken) {
        const provided = String(req.get('asaas-access-token') || '').trim();
        if (provided !== expectedToken) {
          res.status(401).json({ error: 'Token de webhook Asaas inválido.' });
          return;
        }
      }

      const event = String(req.body?.event || '').trim();
      const payment = req.body?.payment || {};
      const paymentId = String(payment.id || '').trim();
      const orderId = String(payment.externalReference || '').trim();
      if (!paymentId || !orderId) {
        res.status(200).json({ ignored: true });
        return;
      }

      const orderSnap = await db.collection('orders').doc(orderId).get();
      if (!orderSnap.exists) {
        res.status(200).json({ ignored: true });
        return;
      }
      const orderData = orderSnap.data();
      const asaasConn = await resolveStoreAsaasConnection(
        String(orderData.storeOwnerUid || ''),
      );

      // Consulta autoritativa no servidor do Asaas
      const verifiedPayment = await asaasRequest(
        asaasConn,
        `/payments/${paymentId}`,
      );

      await applyVerifiedPaymentStatus({
        orderId,
        chargeId: verifiedPayment.id,
        asaasStatus: verifiedPayment.status,
        paidValueReais: verifiedPayment.value,
        eventKey: `${paymentId}:${event || verifiedPayment.status}`,
        source: 'webhook',
      });

      res.status(200).json({ received: true });
    } catch (error) {
      res.status(500).json({ error: error.message || 'Erro no webhook Asaas.' });
    }
  },
);

/**
 * Consulta autoritativa sob demanda no servidor do Asaas para atualizar o status
 * de um pedido (útil para confirmação imediata de Pix ou testes em Sandbox).
 */
exports.syncOrderPaymentStatus = onRequest(
  {
    region: 'us-central1',
    cors: true,
    secrets: ['ASAAS_DEFAULT_SANDBOX_KEY'],
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).json({ error: 'Método não permitido.' });
      return;
    }
    try {
      const decodedUser = await verifyBearerUser(req);
      const orderId = String(req.body?.orderId || '').trim();
      if (!orderId) {
        res.status(400).json({ error: 'orderId obrigatório.' });
        return;
      }

      const orderSnap = await db.collection('orders').doc(orderId).get();
      if (!orderSnap.exists) {
        res.status(404).json({ error: 'Pedido não encontrado.' });
        return;
      }
      const order = orderSnap.data();
      if (
        order.customerUid !== decodedUser.uid &&
        order.storeOwnerUid !== decodedUser.uid
      ) {
        res.status(403).json({ error: 'Sem permissão para consultar este pedido.' });
        return;
      }

      const chargeId = String(order.charge?.chargeId || '').trim();
      if (!chargeId) {
        res.status(200).json({ orderId, order });
        return;
      }

      const asaasConn = await resolveStoreAsaasConnection(
        String(order.storeOwnerUid || ''),
      );
      const verifiedPayment = await asaasRequest(
        asaasConn,
        `/payments/${chargeId}`,
      );

      const updated = await applyVerifiedPaymentStatus({
        orderId,
        chargeId: verifiedPayment.id,
        asaasStatus: verifiedPayment.status,
        paidValueReais: verifiedPayment.value,
        eventKey: '',
        source: 'asaas_sync',
      });

      res.status(200).json({
        orderId,
        order: updated || order,
      });
    } catch (error) {
      const status = error.statusCode || 500;
      res.status(status).json({
        error: error.message || 'Não foi possível verificar o pagamento.',
      });
    }
  },
);
