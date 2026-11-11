# Arquitetura do aplicativo

Este documento descreve a arquitetura planejada para o eTem e orienta como organizar novas funcionalidades.

## Abordagem

O projeto seguirá **Feature-First com Clean Architecture**. O código é organizado primeiro por funcionalidade e, dentro de cada funcionalidade, separado em camadas com responsabilidades distintas. Assim, a interface e as regras de negócio não ficam diretamente dependentes de APIs, bancos de dados ou detalhes de implementação.

## Estrutura planejada

```text
lib/
├── core/                              # Recursos compartilhados entre funcionalidades
│   ├── errors/
│   ├── location/
│   ├── networking/
│   └── theme/
└── features/
    ├── authentication/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    └── product_search/
        ├── data/
        │   ├── datasources/
        │   ├── models/
        │   └── repositories/
        ├── domain/
        │   ├── entities/
        │   ├── repositories/
        │   └── use_cases/
        └── presentation/
            ├── pages/
            ├── providers/
            └── widgets/
```

Esta é uma estrutura de referência para novos recursos e será criada gradualmente, conforme as funcionalidades forem implementadas. A organização atual ainda é inicial; por exemplo, a autenticação está em `features/authentication/screens/`. Não é necessário migrar todo o código existente antes de haver necessidade.

## Camadas

### Presentation

Contém páginas, widgets e estado da interface. Recebe as ações da pessoa usuária, aciona os casos de uso e apresenta carregamento, resultados e erros. Não deve acessar APIs ou bancos de dados diretamente.

### Domain

Contém regras de negócio independentes de Flutter e de serviços externos: entidades, contratos de repositórios e casos de uso. Por exemplo, define como filtrar produtos por cidade ou ordenar resultados por proximidade.

### Data

Implementa os contratos definidos pelo domínio. Busca ou persiste dados por meio de fontes de dados, como uma API, converte respostas em modelos e fornece as entidades esperadas pelo domínio.

### Core

Contém código realmente compartilhado por mais de uma funcionalidade, como tema, rede, tratamento de erros e recursos de localização. Código específico de uma funcionalidade deve permanecer dentro dela.

## Fluxo e dependências

Uma busca de produtos percorre as camadas da seguinte forma:

```text
Página/widgets → caso de uso → contrato do repositório ← implementação de dados → API/banco
```

O domínio define o contrato do repositório e a camada de dados o implementa. A apresentação depende do domínio; os detalhes externos ficam na camada de dados. Dessa forma, a interface e as regras não ficam presas a uma fonte específica.

Na busca, a interface poderá enviar a cidade e, se informado, o CEP. O domínio define como combinar esses filtros e priorizar resultados próximos quando houver dados de localização disponíveis. A camada de dados consulta a fonte de produtos e fornece as informações necessárias. Só é possível calcular proximidade se os produtos ou estabelecimentos tiverem localização compatível.

## Orientações para contribuir

- Crie novos recursos em `features/<nome_da_funcionalidade>/`.
- Mantenha cada classe na camada correspondente à sua responsabilidade: não coloque regras de negócio em widgets nem chamadas de API em páginas.
- Use contratos no domínio para separar o que o recurso precisa de como os dados são obtidos.
- Compartilhe código em `core/` somente quando ele for usado por mais de uma funcionalidade.
- Cubra regras de negócio com testes unitários e fluxos de interface com testes de widgets.
- A ferramenta de gerenciamento de estado será definida conforme a implementação; ela complementa, mas não altera, a divisão de responsabilidades desta arquitetura.
