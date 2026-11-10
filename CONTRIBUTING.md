# Guia de Contribuição

Este documento define o padrão de commits e o fluxo de trabalho para contribuir com o **eTem**, um marketplace mobile desenvolvido com Flutter.

## 1. Branches

| Branch | Finalidade |
| --- | --- |
| `main` | Versão estável do projeto, pronta para publicação. |
| `develop` | Branch principal de desenvolvimento e integração. |

## 2. Padrão de commits

Todos os commits devem utilizar um prefixo que identifique o tipo de alteração.

| Prefixo | Finalidade |
| --- | --- |
| `feat` | Nova funcionalidade. |
| `fix` | Correção de erros. |
| `docs` | Alterações na documentação. |
| `refactor` | Refatoração de código. |
| `style` | Ajustes visuais e de formatação sem mudança de comportamento. |
| `test` | Criação ou alteração de testes. |
| `chore` | Configurações e manutenção. |
| `perf` | Melhorias de desempenho. |

**Exemplos:**

```text
feat: adiciona busca por categorias
fix: corrige localização de lojas próximas
docs: atualiza guia de contribuição
refactor: reorganiza catálogo de produtos
style: ajusta layout dos favoritos
test: adiciona testes de pesquisa
chore: atualiza dependências
perf: otimiza carregamento do catálogo
```

## 3. Primeiro acesso ao projeto

Pré-requisitos: Git e Flutter instalados.

```bash
git clone https://github.com/Edfran12/eTem.git
cd eTem
git checkout develop
git pull origin develop
```

Quando o código Flutter e o arquivo `pubspec.yaml` estiverem disponíveis, instale as dependências:

```bash
flutter pub get
```

## 4. Fluxo de desenvolvimento

Utilize este procedimento ao iniciar uma atividade:

**1. Atualize a branch de desenvolvimento:**

```bash
git checkout develop
git pull origin develop
```

**2. Faça as alterações e valide o que foi desenvolvido.** Para código Flutter, execute, quando aplicável:

```bash
flutter analyze
flutter test
```

**3. Adicione e registre as alterações:**

```bash
git add .
git commit -m "feat: descrição da alteração"
```

**4. Envie as alterações para o repositório:**

```bash
git push origin develop
```

## 5. Publicação em produção

Após as alterações serem concluídas, revisadas e testadas:

**1. Atualize a branch principal:**

```bash
git checkout main
git pull origin main
```

**2. Incorpore as alterações da `develop`:**

```bash
git merge develop
```

**3. Envie a atualização:**

```bash
git push origin main
```

## 6. Sincronizar as branches

Após a publicação, sincronize a `develop` com a `main`:

```bash
git checkout develop
git merge main
git push origin develop
```

## 7. Regras gerais

- Não faça commits diretamente na `main`.
- Todo desenvolvimento deve acontecer na `develop`.
- Utilize mensagens de commit objetivas e padronizadas.
- Atualize a `develop` antes de iniciar novas atividades.
- Teste as alterações antes da publicação.
- Não publique alterações sem validação.
- Mantenha a `main` estável e pronta para publicação.
