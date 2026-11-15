# Modelagem e Arquitetura de Dados — eTem

Este documento detalha como os dados do **eTem** foram estruturados, modelados e organizados entre o domínio da aplicação, a persistência no **Cloud Firestore** e o armazenamento de mídias no **Cloudinary**.

---

## 1. Visão Geral da Arquitetura

O eTem adota princípios da **Clean Architecture** e modelagem NoSQL otimizada para leitura em tempo real e economia de operações (reads/writes) no Cloud Firestore:

```text
[ Cloudinary CDN ] <────── Upload direto assíncrono (Fotos/Banners/Logos)
        ▲
        │ URLs HTTPS seguras
        ▼
[ Cloud Firestore ]
  ├── storeProfiles/ {ownerUid}       -> Identidade da loja, cores, história e diretores
  ├── storeProducts/ {productId}      -> Catálogo de produtos com dados denormalizados da loja
  ├── mediaAssets/ {assetId}          -> Catálogo de mídias do usuário para reaproveitamento
  └── advertisementSettings/ {id}    -> Campanhas e carrossel de publicidade
        ▲
        │ Stream em tempo real (watchProfile / watchProducts)
        ▼
[ Flutter Domain Entities ]
  ├── StoreAccountProfile             -> Entidade pura da conta da loja
  ├── Product                         -> Entidade individual do produto
  └── StoreProfile                    -> Agregação da loja + catálogo (usada na UI de Vitrine)
```

---

## 2. Entidades do Domínio e Coleções Firestore

### 2.1. `StoreAccountProfile` (Coleção: `storeProfiles`)

Documento único por lojista identificado pelo `ownerUid`. Armazena a identidade visual completa, dados de contato, história institucional e configurações das 3 abas da loja.

#### Estrutura do Documento:
| Campo | Tipo | Descrição |
|---|---|---|
| `name` | `String` | Nome comercial da loja |
| `description` | `String` | Breve slogan ou descrição de apresentação |
| `storeStory` | `String` | História longa e diferenciais (Aba *Sobre a Loja*) |
| `phone` | `String` | Telefone comercial / WhatsApp de atendimento |
| `address` | `String` | Endereço físico da loja |
| `neighborhood` | `String` | Bairro de atuação |
| `city` | `String` | Cidade de localização |
| `logoUrl` | `String` | URL HTTPS da logomarca da loja no Cloudinary |
| `primaryColorValue` | `int` | Cor primária da identidade (código ARGB em inteiro) |
| `secondaryColorValue` | `int` | Cor secundária da vitrine (código ARGB em inteiro) |
| `bannerTitle` | `String` | Título do banner de destaque na Vitrine |
| `bannerDescription` | `String` | Mensagem do banner de destaque na Vitrine |
| `categoryOrder` | `List<String>` | Ordem de exibição personalizada das categorias |
| `featuredProductIds`| `List<String>` | IDs dos produtos promovidos no topo da Vitrine |
| `directorName1` | `String` | Nome do 1º responsável / fundador |
| `directorRole1` | `String` | Cargo do 1º responsável |
| `directorPhotoUrl1` | `String` | Foto do 1º responsável (Cloudinary) |
| `directorName2` | `String` | Nome do 2º responsável (opcional) |
| `directorRole2` | `String` | Cargo do 2º responsável (opcional) |
| `directorPhotoUrl2` | `String` | Foto do 2º responsável (Cloudinary) |
| `promoCardTitle1` | `String` | Título do 1º card promocional na aba Produtos |
| `promoCardDescription1` | `String`| Descrição do 1º card promocional |
| `promoCardBadge1` | `String` | Etiqueta do 1º card (ex: "Oferta Local") |
| `promoCardPhotoUrl1` | `String` | Foto personalizada do 1º card no Cloudinary |
| `promoCardTitle2` | `String` | Título do 2º card promocional na aba Produtos |
| `promoCardDescription2` | `String`| Descrição do 2º card promocional |
| `promoCardBadge2` | `String` | Etiqueta do 2º card (ex: "Menor Preço") |
| `promoCardPhotoUrl2` | `String` | Foto personalizada do 2º card no Cloudinary |

---

### 2.2. `Product` (Coleção: `storeProducts`)

Representa um item à venda no marketplace. Cada produto é indexado pelo seu próprio ID (`productId`).

#### Estrutura do Documento:
| Grupo | Campo | Tipo | Descrição |
|---|---|---|---|
| **Identificação** | `id` | `String` | ID único do produto |
| | `ownerUid` | `String` | UID do lojista proprietário |
| **Comercial** | `name` | `String` | Nome do produto |
| | `category` | `String` | Categoria comercial (ex: "Calçados", "Roupas") |
| | `price` | `String` | Preço de venda formatado (ex: "R$ 49,90") |
| | `oldPrice` | `String` | Preço anterior / de tabela (ex: "R$ 69,90") |
| | `discount` | `int` | Percentual de desconto calculado automaticamente |
| | `imageUrl` | `String` | URL da foto do produto no Cloudinary |
| | `description` | `String` | Descrição detalhada do produto |
| | `published` | `bool` | Visibilidade na loja (`true` = ativo, `false` = oculto) |
| | `sortOrder` | `int` | Ordem de exibição manual dentro da loja |
| **Desnormalização da Loja** | `store` | `String` | Nome da loja no momento da publicação |
| | `neighborhood` | `String` | Bairro da loja |
| | `city` | `String` | Cidade da loja |
| | `distanceInKm` | `double` | Distância calculada em relação ao cliente |
| | `hasDistance` | `bool` | Se a distância foi calculada por GPS |
| | `storeLogoUrl` | `String` | Logo da loja para listagens globais |
| | `storePrimaryColorValue` | `int` | Cor principal da loja |
| | `storeSecondaryColorValue` | `int` | Cor secundária da loja |
| | `storePhone` / `storeAddress` | `String` | Contato rápido sem precisar de join |

---

### 2.3. Agregação `StoreProfile` (Camada de Apresentação)

Diferente de uma tabela de banco, `StoreProfile` é uma **entidade de composição** (View Model de Domínio). Ela combina:
1. Os dados cadastrais da loja (`StoreAccountProfile`)
2. A lista de produtos pertencentes àquela loja (`List<Product>`)

Através do método de fábrica `StoreProfile.fromProducts(products)`, qualquer lista de produtos buscada no app pode ser agrupada instantaneamente em um perfil de loja rico, permitindo navegar entre lojas e carregar a vitrine com zero overhead.

---

### 2.4. `MediaAsset` (Coleção: `mediaAssets`)

Cada foto enviada pelo lojista para o Cloudinary tem seu registro catalogado nesta coleção:
* `id`: ID do documento.
* `userId`: `ownerUid` do lojista (isolamento seguro multitenant).
* `url`: URL pública HTTPS otimizada.
* `publicId`: Identificador interno do Cloudinary (para deleções ou transformações).
* `type`: Tipo de mídia (`produto`, `perfil`, `destaque`, etc.).
* `createdAt`: Timestamp para paginação cronológica reversa na galeria.

---

## 3. Estrutura Visual da Loja em 3 Abas

A modelagem de dados foi desenhada para atender diretamente à estrutura visual de 3 abas da loja:

```text
┌──────────────────────────────────────────────────────────┐
│  [Logo]  Nome da Loja   • Bairro - Cidade   [Editar Loja]│
│  Descrição comercial curta                               │
├─────────────────┬───────────────────┬────────────────────┤
│     Vitrine     │     Produtos      │   Sobre a Loja     │
└─────────────────┴───────────────────┴────────────────────┘
```

### Aba 1: Vitrine
* **Banner de Destaque:** `bannerTitle` e `bannerDescription`.
* **Cores Customizadas:** `primaryColorValue` e `secondaryColorValue` aplicadas em gradientes.
* **Produtos em Destaque:** Lista filtrada via `featuredProductIds`.
* **Chips de Categorias:** Calculados a partir das categorias ativas da loja respeitando `categoryOrder`.

### Aba 2: Produtos
* **Cards de Promoção Saltar (Jump Promo Cards):** 
  * Card 1: `promoCardTitle1`, `promoCardDescription1`, `promoCardBadge1`, `promoCardPhotoUrl1`.
  * Card 2: `promoCardTitle2`, `promoCardDescription2`, `promoCardBadge2`, `promoCardPhotoUrl2`.
  * Altura otimizada (252px) sem risco de overflow.
* **Catálogo Completo:** Filtro por categoria, ordenação por preço/nome, e botão **+ Novo Produto** em tempo real quando no modo lojista.

### Aba 3: Sobre a Loja
* **Nossa História:** Texto institucional completo (`storeStory`).
* **Responsáveis pela Loja:** Até 2 diretores/fundadores com nome, cargo e foto (`directorName1`, `directorRole1`, `directorPhotoUrl1`, etc.).
* **Contato e Localização:** Endereço físico, bairro, cidade e botão direto para WhatsApp/telefone (`phone`).

---

## 4. Decisões de Modelagem e Boas Práticas

1. **Desnormalização Controlada (NoSQL Pattern):**
   * Produtos carregam informações básicas da loja (`store`, `storeLogoUrl`, `storePhone`, `neighborhood`).
   * **Vantagem:** Na busca global ou listagem de produtos próximos, cada card de produto é renderizado com **1 única leitura** no Firestore, eliminando o problema clássico de *N+1 queries*.

2. **Edição In-Place e Modo Proprietário (`isOwnerMode`):**
   * O cliente público e o lojista visualizam exatamente o mesmo template (`StoreProfilePage`).
   * Quando `isOwnerMode == true`, a interface ativa botões visuais diretos (ícones de caneta, botões de trocar foto, adicionar produto).
   * As alterações salvam via Streams reativos (`watchProfile`), refletindo instantaneamente sem necessidade de reload.

3. **Abstração 100% Visual (Sem URLs manuais):**
   * Nenhum campo de entrada de texto para URL é exibido ao usuário.
   * Toda imagem é selecionada visualmente via **Galeria**, **Câmera** ou pela **Nuvem do Cloudinary** (reutilizando fotos enviadas anteriormente).

4. **Contratos Imutáveis e `copyWith`:**
   * Todas as entidades são imutáveis (`const` constructors).
   * Atualizações parciais utilizam o padrão `copyWith`, preservando integridade de dados e facilitando testes automatizados.

