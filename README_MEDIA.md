# 📸 Arquitetura de Mídia e Integração Cloudinary — eTem

Este documento descreve como foi concebida e desenvolvida a arquitetura de armazenamento, organização e reutilização de imagens no aplicativo **eTem**, integrando o **Cloudinary** com o **Firebase (Auth e Firestore)**.

---

## 1. Contexto e Motivação

Nas versões iniciais, as imagens de banners e anúncios eram armazenadas como strings codificadas em **Base64** dentro do `SharedPreferences` local e no Firestore. Esse modelo apresentava sérias limitações:
1. **Limite de 1 MB por documento no Firestore:** Poucas fotos em Base64 podiam estourar a cota de tamanho do documento.
2. **Consumo excessivo de rede e memória:** Toda consulta de dados baixava megabytes de texto Base64, tornando o app lento.
3. **Falta de reutilização:** Se um lojista quisesse usar a mesma foto em dois cards, precisava reenviar a imagem do dispositivo.

**A Solução:** Migrar para uma arquitetura híbrida de nuvem, onde o **Cloudinary** armazena e distribui os arquivos via CDN otimizada, e o **Firestore** mantém apenas referências e metadados leves em uma **Galeria de Mídia Paginada**.

---

## 2. Divisão de Responsabilidades

| Tecnologia | Responsabilidade |
| :--- | :--- |
| **Firebase Authentication** | Identifica com exclusividade o anunciante autenticado por meio do seu `UID`. |
| **Cloudinary** | Armazena, comprime, transforma e entrega as imagens em alta velocidade via CDN segura (`https`). |
| **Cloud Firestore (`mediaAssets`)** | Catálogo indexado com o histórico de mídia de cada anunciante para alimentar a galeria. |
| **Firestore Security Rules** | Garante o isolamento estrito de dados entre diferentes anunciantes. |
| **Flutter App (eTem)** | Orquestra o upload direto, a gestão de campanhas e a exibição da galeria com paginação. |

---

## 3. Organização de Pastas no Cloudinary

Para evitar que imagens fiquem jogadas de forma desordenada na raiz da conta do Cloudinary, os uploads são categorizados dinamicamente pela finalidade e pelo `UID` do usuário:

```text
etem/
├── banners/
│   └── {userId}/              # Banners publicitários do carrossel
├── produtos/
│   └── {userId}/
│       └── {productId}/       # Fotos do catálogo de produtos
├── perfis/
│   └── {userId}/              # Logotipos e fotos de capa da loja
└── categorias/                # Imagens e ícones gerais da plataforma
```

> **Por que usar o `userId` em vez do nome da loja?**
> Nomes comerciais podem se repetir, conter caracteres especiais ou mudar ao longo do tempo. O `userId` gerado pelo Firebase Authentication é único, imutável e seguro contra colisões.

---

## 4. Segurança e Upload em Modo *Unsigned*

Uma premissa fundamental de segurança adotada foi **não expor credenciais administrativas no aplicativo cliente**:

* **Sem API Secret no Frontend:** O `API Secret` concede controle total sobre a conta Cloudinary e jamais deve ser embutido em código Flutter (Web ou Mobile).
* **Upload Preset Unsigned (`etem26`):** O upload é feito diretamente para o endpoint público da API do Cloudinary (`/v1_1/<cloud_name>/image/upload`) utilizando o preset `etem26`, configurado especificamente para modo não assinado.
* **Multipart HTTP padronizado:** O envio em [cloudinary_image_uploader.dart](file:///c:/dev/etem/lib/features/product_search/data/datasources/cloudinary_image_uploader.dart) inclui:
  * `file`: Bytes da imagem acompanhados do cabeçalho `filename`.
  * `folder`: Pasta de destino correspondente ao contexto e `userId`.
  * `tags`: Tags de busca (ex: `banner`, `userId_{uid}`).

---

## 5. Modelagem da Galeria no Firestore (`mediaAssets`)

Cada upload bem-sucedido gera um registro na coleção `mediaAssets` com os seguintes campos:

```json
{
  "imageUrl": "https://res.cloudinary.com/.../banner_123.jpg",
  "publicId": "etem/banners/user_xyz/banner_123",
  "userId": "user_xyz",
  "productId": null,
  "type": "banner",
  "createdAt": "2026-11-12T21:30:00Z",
  "fileName": "banner_123.jpg"
}
```

### Arquivos criados:
* [media_asset.dart](file:///c:/dev/etem/lib/features/media/domain/entities/media_asset.dart): Entidade de domínio representando a mídia.
* [media_asset_repository.dart](file:///c:/dev/etem/lib/features/media/data/repositories/media_asset_repository.dart): Repositório com suporte a:
  * `saveAsset()`: Gravação atômica do metadado.
  * `getAssetsSnapshot()`: Consulta paginada por cursor (`startAfterDocument`), limitando o carregamento inicial (16 itens por página) e ordenando por data decrescente.

---

## 6. Regras de Segurança Multi-Tenant (`firestore.rules`)

Para garantir que nenhum anunciante visualize ou use fotos privadas de outro comerciante, foram definidas regras granulares no arquivo [firestore.rules](file:///c:/dev/etem/firestore.rules):

```rules
match /mediaAssets/{assetId} {
  allow read: if signedIn() && (resource.data.userId == request.auth.uid || isAdmin());
  allow create: if signedIn() && (request.resource.data.userId == request.auth.uid || isAdmin());
  allow update, delete: if signedIn() && (resource.data.userId == request.auth.uid || isAdmin());
}
```

---

## 7. Experiência do Usuário e Interface (UI/UX)

A tela de administração de carrossel ([admin_carousel_settings_page.dart](file:///c:/dev/etem/lib/features/profile/presentation/pages/admin_carousel_settings_page.dart)) ganhou novos recursos integrados com o [media_gallery_dialog.dart](file:///c:/dev/etem/lib/features/media/presentation/widgets/media_gallery_dialog.dart):

1. **Botão "Galeria salva" nos cards:** Permite trocar a foto do banner selecionando qualquer imagem que o lojista já tenha enviado no passado.
2. **Botão "Nova da Galeria":** Cria uma nova campanha imediatamente a partir de fotos já cadastradas.
3. **Modal com Paginação Sob Demanda:**
   * Abas de filtro: *Banners*, *Produtos*, *Perfis* e *Todos*.
   * Grade responsiva de miniaturas com exibição da data de cadastro.
   * Carregamento em lotes (scroll infinito / botão "Carregar mais").
4. **Zero Latência no Reúso:** Como a imagem já está no Cloudinary, selecioná-la da galeria aplica a URL existente instantaneamente, sem gastar cota de upload ou tempo de envio do lojista.

---

## 8. Como Executar e Configurar

As variáveis de ambiente do Cloudinary podem ser injetadas em tempo de build/execução ou utilizar os valores padrão já integrados ao código:

```bash
# Executando no Flutter Web com parâmetros customizados:
flutter run -d web-server --web-port 8080 \
  --dart-define=CLOUDINARY_CLOUD_NAME=drr6xwcdk \
  --dart-define=CLOUDINARY_UPLOAD_PRESET=etem26
```

#Comando normal com navegador
flutter run -d web-server --web-port 8080
