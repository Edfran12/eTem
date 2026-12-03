/**
 * Servidor leve de Checkout eTem + Asaas (Pix & Boleto) — 100% gratuito,
 * sem necessidade de plano Blaze no Firebase.
 *
 * - Usa apenas módulos nativos do Node 18+/20+ (sem precisar de npm install).
 * - Lê a chave Asaas Sandbox de `functions/.env.local` (nunca exposta no app).
 * - Recalcula preços oficiais no servidor consultando `storeProducts` e
 *   `storeProfiles` via Firestore REST API.
 * - Gera cobranças reais de Pix (QR Code + copia e cola) e Boleto (PDF + linha
 *   digitável) na API v3 do Asaas Sandbox (ou chave própria da loja).
 * - Verifica confirmação real de pagamento no servidor do Asaas.
 *
 * Para iniciar: `node functions/server.js`
 */

const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const os = require('os');
const PORT = Number(process.env.PORT || 8787);
const PROJECT_ID = process.env.FIREBASE_PROJECT_ID || 'etem-f60dc';
const FIRESTORE_BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
const ASAAS_SANDBOX_BASE = 'https://api-sandbox.asaas.com/v3';
const ASAAS_PROD_BASE = 'https://api.asaas.com/v3';
const ORDERS_FILE = process.env.VERCEL
  ? path.join(os.tmpdir(), 'etem_orders.json')
  : path.join(__dirname, '.local_orders.json');

// Carrega functions/.env.local se existir
function loadEnvFile(filePath) {
  if (!fs.existsSync(filePath)) return;
  const content = fs.readFileSync(filePath, 'utf8');
  for (const rawLine of content.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq === -1) continue;
    const key = line.slice(0, eq).trim();
    let val = line.slice(eq + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"')) ||
      (val.startsWith("'") && val.endsWith("'"))
    ) {
      val = val.slice(1, -1);
    }
    if (key && !process.env[key]) {
      process.env[key] = val;
    }
  }
}

loadEnvFile(path.join(__dirname, '.env.local'));
loadEnvFile(path.join(__dirname, '.env'));

function readOrdersDb() {
  try {
    if (!fs.existsSync(ORDERS_FILE)) return {};
    return JSON.parse(fs.readFileSync(ORDERS_FILE, 'utf8')) || {};
  } catch {
    return {};
  }
}

function writeOrdersDb(dbObj) {
  fs.writeFileSync(ORDERS_FILE, JSON.stringify(dbObj, null, 2), 'utf8');
}

function decodeFirestoreValue(val) {
  if (!val || typeof val !== 'object') return null;
  if ('stringValue' in val) return val.stringValue;
  if ('integerValue' in val) return Number(val.integerValue);
  if ('doubleValue' in val) return Number(val.doubleValue);
  if ('booleanValue' in val) return Boolean(val.booleanValue);
  if ('timestampValue' in val) return val.timestampValue;
  if ('nullValue' in val) return null;
  if ('arrayValue' in val) {
    return (val.arrayValue.values || []).map(decodeFirestoreValue);
  }
  if ('mapValue' in val) {
    return decodeFirestoreFields(val.mapValue.fields || {});
  }
  return null;
}

function decodeFirestoreFields(fields) {
  const out = {};
  for (const [k, v] of Object.entries(fields || {})) {
    out[k] = decodeFirestoreValue(v);
  }
  return out;
}

async function getFirestoreDoc(collection, docId, bearerToken) {
  const headers = bearerToken ? { Authorization: `Bearer ${bearerToken}` } : {};
  const resp = await fetch(
    `${FIRESTORE_BASE}/${encodeURIComponent(collection)}/${encodeURIComponent(docId)}`,
    { headers },
  );
  if (resp.status === 404) return null;
  if (!resp.ok) return null;
  const json = await resp.json();
  return decodeFirestoreFields(json.fields || {});
}

function decodeJwtPayload(token) {
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const jsonStr = Buffer.from(base64, 'base64').toString('utf8');
    return JSON.parse(jsonStr);
  } catch {
    return null;
  }
}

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
  const m = String(dt.getMonth() + 1).padStart(2, '0');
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

async function resolveAsaasConnection(storeOwnerUid, bearerToken) {
  let customKey = '';
  let environment = 'sandbox';
  if (storeOwnerUid) {
    const cfg = await getFirestoreDoc(
      'storePaymentConfigs',
      storeOwnerUid,
      bearerToken,
    );
    if (cfg && cfg.useDefaultSandbox === false && String(cfg.apiKey || '').trim()) {
      customKey = String(cfg.apiKey).trim();
      environment = cfg.environment === 'production' ? 'production' : 'sandbox';
    }
  }
  const apiKey =
    customKey || String(process.env.ASAAS_DEFAULT_SANDBOX_KEY || '').trim();
  if (!apiKey) {
    throw Object.assign(
      new Error('ASAAS_DEFAULT_SANDBOX_KEY não configurada em functions/.env.local.'),
      { statusCode: 503 },
    );
  }
  return {
    environment,
    apiKey,
    baseUrl: environment === 'production' ? ASAAS_PROD_BASE : ASAAS_SANDBOX_BASE,
  };
}

async function asaasRequest(conn, apiPath, { method = 'GET', body } = {}) {
  const resp = await fetch(`${conn.baseUrl}${apiPath}`, {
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

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers':
      'Content-Type, Authorization, X-Idempotency-Key',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  });
  res.end(body);
}

function readJsonBody(req) {
  if (req.body !== undefined && req.body !== null) {
    if (typeof req.body === 'object') return Promise.resolve(req.body);
    if (typeof req.body === 'string' && req.body.trim()) {
      try {
        return Promise.resolve(JSON.parse(req.body));
      } catch {
        return Promise.reject(
          Object.assign(new Error('JSON inválido.'), { statusCode: 400 }),
        );
      }
    }
  }
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', (chunk) => {
      data += chunk;
      if (data.length > 1024 * 1024) {
        reject(Object.assign(new Error('Payload muito grande.'), { statusCode: 413 }));
      }
    });
    req.on('end', () => {
      if (!data.trim()) return resolve({});
      try {
        resolve(JSON.parse(data));
      } catch {
        reject(Object.assign(new Error('JSON inválido.'), { statusCode: 400 }));
      }
    });
    req.on('error', reject);
  });
}

function extractUserFromReq(req) {
  const auth = req.headers.authorization || '';
  if (!auth.startsWith('Bearer ')) {
    throw Object.assign(new Error('Token de autenticação ausente.'), {
      statusCode: 401,
    });
  }
  const token = auth.slice('Bearer '.length).trim();
  const payload = decodeJwtPayload(token);
  const uid = payload?.user_id || payload?.sub || '';
  if (!uid) {
    throw Object.assign(new Error('Sessão inválida. Faça login novamente.'), {
      statusCode: 401,
    });
  }
  return {
    uid: String(uid),
    email: String(payload?.email || ''),
    name: String(payload?.name || ''),
    token,
  };
}

async function handleRequest(req, res) {
  if (req.method === 'OPTIONS') {
    sendJson(res, 204, {});
    return;
  }

  const url = new URL(req.url, `http://localhost:${PORT}`);
  const rawPathname = url.pathname;
  const pathname = rawPathname.startsWith('/api/')
    ? rawPathname.slice('/api'.length)
    : rawPathname === '/api'
      ? '/health'
      : rawPathname;

  try {
    if (req.method === 'GET' && pathname === '/health') {
      sendJson(res, 200, {
        ok: true,
        provider: 'asaas',
        hasDefaultSandboxKey: Boolean(process.env.ASAAS_DEFAULT_SANDBOX_KEY),
      });
      return;
    }

    // Lista pedidos do consumidor autenticado
    if (req.method === 'GET' && pathname === '/orders') {
      const user = extractUserFromReq(req);
      const dbObj = readOrdersDb();
      const list = Object.entries(dbObj)
        .filter(([, ord]) => ord.customerUid === user.uid)
        .map(([id, ord]) => ({ id, ...ord }))
        .sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)));
      sendJson(res, 200, { orders: list });
      return;
    }

    // Consulta um pedido específico
    if (req.method === 'GET' && pathname.startsWith('/orders/')) {
      const user = extractUserFromReq(req);
      const orderId = decodeURIComponent(pathname.slice('/orders/'.length));
      const dbObj = readOrdersDb();
      const order = dbObj[orderId];
      if (!order) {
        sendJson(res, 404, { error: 'Pedido não encontrado.' });
        return;
      }
      if (order.customerUid !== user.uid && order.storeOwnerUid !== user.uid) {
        sendJson(res, 403, { error: 'Sem permissão.' });
        return;
      }
      sendJson(res, 200, { orderId, order });
      return;
    }

    // Cria pedido e gera Pix ou Boleto real no Asaas Sandbox
    if (req.method === 'POST' && pathname === '/createOrderCheckout') {
      const user = extractUserFromReq(req);
      const body = await readJsonBody(req);
      const idempotencyKey = String(
        req.headers['x-idempotency-key'] || body.idempotencyKey || '',
      ).trim();
      if (!idempotencyKey) {
        sendJson(res, 400, { error: 'Chave de idempotência obrigatória.' });
        return;
      }

      const dbObj = readOrdersDb();
      for (const [existingId, existingOrd] of Object.entries(dbObj)) {
        if (
          existingOrd.customerUid === user.uid &&
          existingOrd.idempotencyKey === idempotencyKey
        ) {
          sendJson(res, 200, { orderId: existingId, order: existingOrd });
          return;
        }
      }

      const storeOwnerUid = String(body.storeOwnerUid || '').trim();
      const fulfillmentType =
        body.fulfillmentType === 'delivery' ? 'delivery' : 'pickup';
      const paymentMethod = body.paymentMethod === 'boleto' ? 'boleto' : 'pix';
      const requestedItems = Array.isArray(body.items) ? body.items : [];
      const payer = body.payer || {};
      const payerName = String(payer.name || user.name || '').trim();
      const payerEmail = String(payer.email || user.email || '').trim();
      const payerCpf = String(payer.cpf || '').replace(/\D/g, '');

      if (!storeOwnerUid || requestedItems.length === 0) {
        sendJson(res, 400, {
          error: 'Informe a loja e ao menos um produto válido.',
        });
        return;
      }
      if (!payerEmail || payerCpf.length !== 11) {
        sendJson(res, 400, {
          error: 'Informe um e-mail e CPF válidos (11 dígitos).',
        });
        return;
      }

      const storeData =
        (await getFirestoreDoc('storeProfiles', storeOwnerUid, user.token)) || {};

      const validatedItems = [];
      let subtotalCents = 0;

      for (const rawItem of requestedItems) {
        const productId = String(rawItem.productId || '').trim();
        const quantity = Math.min(
          99,
          Math.max(1, Number.parseInt(rawItem.quantity, 10) || 1),
        );
        const p = await getFirestoreDoc('storeProducts', productId, user.token);
        if (!p || p.published !== true) {
          sendJson(res, 400, {
            error: `Produto ${productId} indisponível no catálogo.`,
          });
          return;
        }
        if (String(p.ownerUid || '').trim() !== storeOwnerUid) {
          sendJson(res, 400, {
            error: 'Todos os produtos do pedido devem ser da mesma loja.',
          });
          return;
        }
        const unitPriceCents = parsePriceToCents(p.price);
        if (unitPriceCents <= 0) {
          sendJson(res, 400, {
            error: `Preço inválido para "${p.name || productId}".`,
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

      const asaasConn = await resolveAsaasConnection(storeOwnerUid, user.token);
      const asaasCustomerId = await findOrCreateAsaasCustomer(asaasConn, {
        name: payerName,
        email: payerEmail,
        cpf: payerCpf,
      });

      const orderId = crypto.randomBytes(8).toString('hex');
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
      let expiresAt = `${dueDate}T23:59:59.000Z`;

      if (paymentMethod === 'pix') {
        const pixData = await asaasRequest(
          asaasConn,
          `/payments/${asaasPayment.id}/pixQrCode`,
        );
        qrCodePayload = String(pixData.payload || '');
        qrCodeBase64 = String(pixData.encodedImage || '');
        if (pixData.expirationDate) expiresAt = String(pixData.expirationDate);
      } else {
        try {
          const boletoInfo = await asaasRequest(
            asaasConn,
            `/payments/${asaasPayment.id}/identificationField`,
          );
          boletoDigitableLine = String(boletoInfo.identificationField || '');
        } catch {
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
        customerUid: user.uid,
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
        ...(body.deliveryAddress ? { deliveryAddress: body.deliveryAddress } : {}),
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

      dbObj[orderId] = orderPayload;
      writeOrdersDb(dbObj);

      sendJson(res, 201, { orderId, order: orderPayload });
      return;
    }

    // Verifica confirmação real do pagamento no servidor do Asaas
    if (req.method === 'POST' && pathname === '/syncOrderPaymentStatus') {
      const user = extractUserFromReq(req);
      const body = await readJsonBody(req);
      const orderId = String(body.orderId || '').trim();
      const dbObj = readOrdersDb();
      const order = dbObj[orderId];
      if (!order) {
        sendJson(res, 404, { error: 'Pedido não encontrado.' });
        return;
      }
      if (order.customerUid !== user.uid && order.storeOwnerUid !== user.uid) {
        sendJson(res, 403, { error: 'Sem permissão.' });
        return;
      }

      const chargeId = String(order.charge?.chargeId || '').trim();
      if (!chargeId) {
        sendJson(res, 200, { orderId, order });
        return;
      }

      const asaasConn = await resolveAsaasConnection(
        order.storeOwnerUid,
        user.token,
      );
      const verified = await asaasRequest(asaasConn, `/payments/${chargeId}`);
      const nextStatus = mapAsaasStatus(verified.status);

      if (nextStatus !== order.paymentStatus) {
        const nowIso = new Date().toISOString();
        order.statusHistory = [
          ...(order.statusHistory || []),
          {
            kind: 'payment',
            fromStatus: order.paymentStatus,
            toStatus: nextStatus,
            source: 'asaas_sync',
            note: `Asaas: ${verified.status}.`,
            at: nowIso,
          },
        ];
        order.paymentStatus = nextStatus;
        order.updatedAt = nowIso;
        dbObj[orderId] = order;
        writeOrdersDb(dbObj);
      }

      sendJson(res, 200, { orderId, order });
      return;
    }

    sendJson(res, 404, { error: 'Rota não encontrada.' });
  } catch (error) {
    sendJson(res, error.statusCode || 500, {
      error: error.message || 'Erro interno no servidor de checkout.',
    });
  }
}

if (require.main === module) {
  const server = http.createServer(handleRequest);
  server.listen(PORT, () => {
    console.log(
      `[eTem Checkout Server] Rodando em http://localhost:${PORT} (Asaas Sandbox pronto)`,
    );
  });
}

module.exports = { handleRequest };
