# Instalação e configuração

Este guia explica como preparar o ambiente para executar o **eTem** localmente.

## Pré-requisitos

- Git;
- Flutter SDK instalado e configurado no `PATH`;
- Um editor compatível, como Visual Studio Code ou Android Studio;
- Um dispositivo Android conectado ou um emulador configurado.

Consulte as instruções oficiais para instalar o [Flutter](https://docs.flutter.dev/get-started/install) e configurar um [dispositivo Android](https://docs.flutter.dev/platform-integration/android/setup).

Depois da instalação, verifique o ambiente:

```bash
flutter doctor
```

Resolva os itens necessários indicados pelo comando antes de continuar.

## Obter o projeto

Clone o repositório e entre na branch de desenvolvimento:

```bash
git clone https://github.com/Edfran12/eTem.git
cd eTem
git checkout develop
git pull origin develop
```

## Instalar dependências e executar

Na raiz do projeto Flutter, onde está o arquivo `pubspec.yaml`, execute:

```bash
flutter pub get
```

Confira se há um dispositivo disponível e inicie o aplicativo:

```bash
flutter devices
flutter run
```

> **Estado atual do repositório:** este repositório ainda não contém o código-fonte Flutter nem o arquivo `pubspec.yaml`. Portanto, os comandos `flutter pub get` e `flutter run` só poderão ser executados quando esses arquivos estiverem disponíveis.

## Firebase

O eTem utiliza Firebase. A configuração necessária depende dos serviços e arquivos definidos pelo projeto. Quando os arquivos de configuração Firebase forem adicionados, siga as instruções específicas do projeto e não publique credenciais ou arquivos com segredos no repositório.

## Problemas comuns

- **`flutter` não é reconhecido:** confira se o Flutter SDK está instalado e se sua pasta `bin` foi adicionada ao `PATH`; depois, reabra o terminal.
- **Nenhum dispositivo encontrado:** conecte e autorize um dispositivo Android ou inicie um emulador; valide com `flutter devices`.
- **Dependências não podem ser instaladas:** confirme que está na raiz do projeto e que o arquivo `pubspec.yaml` está presente antes de executar `flutter pub get`.
