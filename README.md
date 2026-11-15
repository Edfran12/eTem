<p align="center">
  <img src="assets/etem-logo.svg" width="350" alt="eTem - Perguntou se tem? eTem!">
</p>

<p align="center">
  Um marketplace mobile que conecta consumidores ao comércio local, facilitando a descoberta de produtos, comparação de preços e localização de lojas próximas.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-2AD08B?style=for-the-badge&logo=flutter&logoColor=173738" />
  <img src="https://img.shields.io/badge/Dart-173738?style=for-the-badge&logo=dart&logoColor=2AD08B" />
  <img src="https://img.shields.io/badge/Projeto-Acadêmico-2AD08B?style=for-the-badge" />
</p>

---

## Sobre o projeto

O **eTem** é uma plataforma mobile desenvolvida com Flutter que tem como objetivo conectar consumidores a lojas físicas da sua cidade.

A proposta é transformar o comércio local em uma vitrine digital coletiva, permitindo que consumidores encontrem produtos, comparem preços e descubram estabelecimentos próximos.

## Objetivo

Fortalecer o comércio local por meio da tecnologia, ampliando a presença digital de pequenos e médios comerciantes e facilitando o acesso dos consumidores aos produtos disponíveis em sua região.

## Funcionalidades

- Pesquisa de produtos;
- Busca por categorias;
- Localização de lojas próximas;
- Comparação de preços;
- Catálogo digital;
- Divulgação de ofertas;
- Favoritos;
- Contato com comerciantes;
- Solicitação e reserva de produtos.

## Tecnologias

- Flutter
- Dart
- Firebase (Auth e Firestore)
- Cloudinary (Armazenamento, CDN e Otimização de Imagens)

## Documentação Técnica Adicional

- [Modelagem e Arquitetura de Dados](README_DATA_MODEL.md): Estrutura de coleções Firestore, entidades de domínio, desnormalização e organização da loja em 3 abas.
- [Arquitetura de Mídia e Integração Cloudinary](README_MEDIA.md): Estrutura de pastas, segurança multi-tenant, upload unsigned e galeria paginada de imagens.

O código Flutter segue uma organização por funcionalidade, com recursos globais compartilhados em `core/`:

```text
lib/
├── core/
│   └── theme/
│       ├── app_colors.dart
│       └── app_theme.dart
├── features/
│   └── authentication/
│       └── screens/
│           └── login_page.dart
└── main.dart
```

Novos componentes e regras devem ficar junto à funcionalidade correspondente. Serviços e modelos serão adicionados conforme as integrações e funcionalidades do aplicativo forem implementadas.

## Contribuindo

Consulte o [Guia de Contribuição](CONTRIBUTING.md) para conhecer o fluxo de trabalho e o padrão de commits do projeto.

## Instalação

Consulte o [guia de instalação](INSTALL.md) para preparar o ambiente de desenvolvimento e executar o projeto.

## Público-alvo

- Consumidores;
- Pequenos e médios comerciantes;
- Lojas de roupas, calçados, eletrônicos, informática e outros segmentos do varejo.

## Impacto social

O eTem busca incentivar o consumo local, fortalecer pequenos negócios e aproximar consumidores dos estabelecimentos de sua própria cidade.

**Mais visibilidade para quem vende. Mais praticidade para quem compra.**

---

<p align="center">
  <strong>eTem! — Perguntou se tem? eTem!</strong>
</p>
