# eTem — Resumo da Aplicação para Apresentação (Slides)

> Documento estruturado por slides para facilitar a montagem da apresentação do projeto **eTem** (marketplace hiperlocal de Feira de Santana - BA).

---

## Slide 1 — Capa: O que é o eTem?

- **Nome:** **eTem** — Marketplace Hiperlocal & Vitrine do Comércio Local
- **Foco:** Conectar consumidores, lojas locais, fornecedores e patrocinadores em **Feira de Santana - BA**
- **Plataformas:** Aplicativo multiplataforma em **Flutter** (Web responsivo para Desktop/Notebook + Android/iOS)
- **Identidade visual:** Design moderno em **verde esmeralda** com suporte nativo a **Modo Escuro** e **Modo Claro**, transições suaves entre telas e layout adaptável para celular e telas grandes.

---

## Slide 2 — Problema & Solução

| Desafio no Comércio Local | Como o eTem Resolve |
|---|---|
| Lojas locais têm baixa visibilidade digital frente a grandes marketplaces | Vitrines personalizadas por loja com geolocalização por CEP/bairro e distância aproximada |
| Clientes não sabem onde encontrar ofertas próximas ou campanhas sazonais da cidade | **Coleções e Campanhas Temáticas** (Verão, Inverno, Natal, Consciência Negra, Nossa Senhora Aparecida, etc.) |
| Falta de canal direto entre consumidor e lojista | **Chat integrado**, comparação de produtos, favoritos e retirada no bairro |
| Dificuldade para cobrar online com segurança | **Checkout completo** com **Pix e Boleto** via integração **Asaas** configurável por loja |

---

## Slide 3 — Perfis de Usuários do Sistema (4 Papéis + Visitante)

O sistema possui **4 perfis autenticados** (gerenciados via Firebase Auth + coleção `users` no Firestore), além da navegação como **Visitante**:

| Perfil (`role`) | Quem é | Principais Recursos |
|---|---|---|

| **1. Cliente** (`customer`) | Consumidor final | Busca por proximidade, favoritos, comparador de preços, chat com lojas, carrinho, checkout (Pix/Boleto) e acompanhamento em **Meus Pedidos** |
| **2. Lojista / Anunciante** (`advertiser`) | Dono de loja local | Dashboard próprio, gestão de perfil/cores/logo da loja, cadastro e destaque de produtos, inscrição em campanhas, configuração de pagamento (Asaas), chat com clientes e acesso a fornecedores |
| **3. Patrocinador** (`sponsor`) | Marca ou parceiro institucional | Painel de autoatendimento para gerenciar perfil institucional, ofertas/serviços e exibição no carrossel de patrocinadores do menu lateral |
| **4. Administrador** (`admin`) | Gestor da plataforma | Controle total: criação de lojas com login/senha e catálogo inicial, alteração de papéis de usuários, gestão e aprovação de campanhas/coleções, patrocinadores, avisos e configurações do carrossel |

> **Observação para o slide:** se quiser apresentar também o **número atual de usuários cadastrados no banco**, consulte a aba **Perfil → Usuários e Lojas → Usuários** no painel Admin (dados em tempo real no Firestore).

---

## Slide 4 — Como Funcionam as Campanhas (Coleções)

No eTem, campanhas e temporadas foram unificadas em um único conceito chamado **Coleções**, com dois tipos:

- **Coleções Promocionais** (`promotional`): foco em descontos e liquidações (ex.: Black Friday, Saldões, Semana do Consumidor).
- **Coleções Temáticas** (`thematic`): foco cultural, sazonal ou religioso (ex.: Consciência Negra, Nossa Senhora Aparecida, Inverno, Verão, Natal, São João, Dia das Mães).

### Ciclo de Vida de uma Campanha (`SeasonLifecycleStatus`)

```mermaid
flowchart LR
    A["1. Planejada"] --> B["2. Inscrições Abertas"]
    B --> C["3. Em Avaliação"]
    C --> D["4. Programada"]
    D --> E["5. Publicada na Home"]
    E --> F["6. Encerrada"]
```

1. **Administrador cria/edita a campanha** no editor em etapas (nome, datas, regras, categorias, banner, cores e ordem de exibição).
2. **Lojistas se inscrevem** pela tela **Temporadas / Campanhas**, escolhendo quais produtos da sua vitrine querem enviar.
3. **Administrador avalia e aprova** as inscrições (lojas e produtos aprovados passam a compor a vitrine oficial da campanha).
4. **Publicação automática na Home:**
   - Campanhas marcadas com `showInHeroCarousel` aparecem no **Carrossel Principal (Hero)** da Home.
   - Todas as coleções ativas aparecem também na seção **Explore coleções** com ordenação configurável pelo Admin.

---

## Slide 5 — Identidade Visual & Personalização das Campanhas

Cada campanha tem **experiência visual imersiva própria** (em tela cheia, sem o menu flutuante atrapalhando a vitrine):

- **Cores personalizáveis pelo Admin:**
  - **Cor do banner e do tema** (altera degradê do banner, fundo da tela, bordas, badges, cards e botões).
  - **Cor das letras do banner** (controle independente para garantir contraste perfeito sobre qualquer imagem).
  - **Formas decorativas** (`Círculos & Arcos`, `Faixas & Planos`, `Raios & Brilho`, `Ondas & Curvas`, `Estrelas & Arabescos`).
- **Adaptação automática Light / Dark:** toda paleta se ajusta ao Modo Claro e ao Modo Escuro.
- **Consistência ponta a ponta:** os cards de produto **e** a tela de **Detalhes do Produto** aberta a partir da campanha herdam exatamente a paleta da campanha.

---

## Slide 6 — Destaques de Campanhas Especiais

### 1. Campanha Consciência Negra *(Educativa + Comércio Afro)*
- Produtos curados ligados à temática (ex.: camisetas em homenagem a **Zumbi dos Palmares**, **André Rebouças**, **Dandara dos Palmares**, **Carolina Maria de Jesus**, **Tereza de Benguela** e **Mestre Bimba**).
- Cada item exibe **claramente a loja responsável** e um **bloco educativo histórico** explicando quem foi a personalidade homenageada e sua importância.
- Filtros por categoria (*Moda e Estilo*, *Alimentação*, *Beleza Afro*, *Acessórios*, *Artesanato*).
- Provisionamento em 1 clique no Admin para criar contas e logins reais das lojas participantes (ex.: *Raízes Afro Moda*, *Ateliê Quilombo Urbano*, *Beleza Ancestral Studio*, *Artesanato Feirense*).

### 2. Campanha Nossa Senhora Aparecida *(Tema Sacro)*
- Paleta dedicada em **azul royal e dourado** com ornamentos sagrados, filtros de categoria, lojas participantes e ordenação (*Destaques*, *Menor preço*, *Maior desconto*).

### 3. Temporada de Inverno *(Layout Editorial)*
- Paleta invernal azul-gelo adaptada ao modo claro e escuro.
- Seletor rápido de visualização de produtos: **Lado a lado** (carrossel horizontal com botão *Comprar agora*) ↔ **Vertical** (grade responsiva).

---

## Slide 7 — Jornada do Cliente (Da Descoberta ao Pagamento)

1. **Navegação Principal (Menu Flutuante):**
   - **Início** (Carrossel Hero, Explore coleções, Lojas próximas e Ofertas)
   - **Buscar** (pesquisa por produto, loja, categoria e proximidade)
   - **Favoritos** *(ou **Vitrine**, quando logado como Lojista)*
   - **Carrinho** (com contador ao vivo e itens agrupados por loja)
   - **Perfil** (conta, pedidos, tema claro/escuro e painéis de gestão)
2. **Detalhes do Produto:**
   - **Modo Visualizar** em tela cheia com zoom de até `4x` (pinça, scroll ou toque duplo).
   - Logo real da loja responsável, distância/bairro, comparador de preços e **Chat direto com a loja**.
3. **Fluxo de Compra Completo (Checkout em 3 etapas):**
   - Carrinho por loja → Dados de entrega/retirada → Escolha de pagamento (**Pix** ou **Boleto** via **Asaas**).
   - Os itens **permanecem no carrinho** caso o cliente saia sem concluir o pagamento, sendo removidos somente após a confirmação.
   - Histórico completo em **Meus Pedidos**.

---

## Slide 8 — Jornada do Lojista & Gestão de Lojas

- **Criação rápida de lojas (Admin):** wizard em 3 etapas com login/senha do lojista, busca de endereço por CEP, escolha de segmento (incluindo *Catolicismo & Religiosos*, *Cultura Afro*, *Artesanato*, *Moda*, *Eletrônicos*, *Mercado*, *Farmácia*, *Pet Shop*, etc. + **categoria personalizada**) e geração opcional de catálogo inicial.
- **Gestão da Vitrine (`StoreManagementPage`):**
  - Publicação e edição de produtos com upload de imagens.
  - Organização por categorias em acordeões e **destaque de produtos na vitrine**.
  - Personalização da marca (logo, foto de capa, cores da loja e história).
- **Pagamentos por Loja:** cada empresa conecta sua própria chave da API **Asaas** (com fallback Sandbox configurado para testes de Pix e Boleto).

---

## Slide 9 — Arquitetura Técnica & Módulos

O projeto é organizado em **arquitetura modular por features** (`lib/features/` — **15 módulos**):

- `authentication` — Login, cadastro, papéis e sincronização de perfil
- `home` — Navegação principal com transições suaves (`_SmoothTabView`)
- `campaigns` — Coleções, temporadas, editor visual, curadoria e aprovações
- `product_search` — Home feed, busca, detalhes do produto e perfil de lojas
- `cart` — Carrinho persistente agrupado por loja
- `orders` — Checkout, pagamento Pix/Boleto (Asaas), webhooks e Meus Pedidos
- `profile` — Perfil do usuário, painel do lojista e painel administrativo
- `favorites` & `comparisons` — Lista de desejos e comparador de ofertas
- `chat` & `communication` — Mensagens cliente↔loja e avisos administrativos
- `sponsors` & `suppliers` — Patrocinadores no menu lateral e rede de fornecedores
- `media` & `offers` — Galeria de mídia e vitrine de descontos

### Stack Tecnológica
- **Frontend:** Flutter / Dart (Material 3, responsivo Mobile + Desktop)
- **Backend & Banco:** Firebase Auth + Cloud Firestore + Regras de Segurança (`firestore.rules`)
- **Pagamentos:** API **Asaas** (Pix QR Code/Copia e Cola + Boleto) via servidor Node.js (`functions/server.js` / Cloud Functions)
- **Mídia:** Upload de imagens via Cloudinary + assets locais
- **Qualidade:** Suíte automatizada de testes de widget e fluxo (`test/widget_test.dart`) + análise estática (`dart analyze`)

---

## Slide 10 — Diferenciais & Conclusão

- **Hiperlocal de verdade:** focado em lojas reais de Feira de Santana, com CEP, bairro e retirada local.
- **Campanhas com propósito:** além de vender, valoriza cultura, fé e história (como na campanha educativa da Consciência Negra).
- **Multi-perfil completo:** atende Cliente, Lojista, Patrocinador e Administrador em uma única aplicação.
- **Pronto para escalar:** arquitetura modular, pagamentos integrados por loja, responsividade Desktop/Mobile e identidade visual consistente.
