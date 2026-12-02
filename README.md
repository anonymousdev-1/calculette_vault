<div align="center">

<img src="docs/screenshots/icon.png" width="128" height="128" alt="Calculatrice icon" />

# calculette_vault · Calculatrice

**A real iOS 26-style calculator that secretly launches one hidden app. Type your code, then "=".**

**Une vraie calculatrice façon iOS 26 qui lance en secret une app cachée. Tapez votre code, puis « = ».**

[![Latest release](https://img.shields.io/github/v/release/anonymousdev-1/calculette_vault?include_prereleases&label=version&color=orange)](https://github.com/anonymousdev-1/calculette_vault/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/anonymousdev-1/calculette_vault/total?color=brightgreen)](https://github.com/anonymousdev-1/calculette_vault/releases)
![iOS](https://img.shields.io/badge/iOS-15%2B-black?logo=apple)
![iPhone & iPad](https://img.shields.io/badge/iPhone%20SE%20%E2%86%92%20iPad%20Pro%2013%22-adaptive-blue)
![Languages](https://img.shields.io/badge/languages-34-green)
[![License](https://img.shields.io/badge/license-AGPL--3.0-lightgrey)](LICENSE)

[**⬇️ Download the latest IPA / Télécharger la dernière IPA**](https://github.com/anonymousdev-1/calculette_vault/releases/latest)

[English](#-english) · [Français](#-français)

</div>

---

## 📸 Screenshots / Captures

| Calculator (light) | Calculator (dark) | Setup: app code | Setup: admin code |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-calculator-light.png" width="200"/> | <img src="docs/screenshots/02-calculator-dark.png" width="200"/> | <img src="docs/screenshots/03-onboarding-app-code.png" width="200"/> | <img src="docs/screenshots/04-onboarding-admin-code.png" width="200"/> |

| Administration | Hidden app | Certificate | Language |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/05-admin.png" width="200"/> | <img src="docs/screenshots/06-hidden-app.png" width="200"/> | <img src="docs/screenshots/07-certificate.png" width="200"/> | <img src="docs/screenshots/08-language.png" width="200"/> |

| Inside Note's | iPad | iPad landscape |
|:---:|:---:|:---:|
| <img src="docs/screenshots/09-nested-in-notes.png" width="200"/> | <img src="docs/screenshots/10-ipad.png" width="200"/> | <img src="docs/screenshots/11-ipad-landscape.png" width="200"/> |

---

## 🇬🇧 English

### Table of contents
1. [What is Calculatrice?](#what-is-calculatrice)
2. [How it works](#how-it-works)
3. [Features](#features)
4. [Requirements](#requirements)
5. [Installation](#installation)
6. [First setup](#first-setup)
7. [Daily use](#daily-use)
8. [Using Calculatrice inside Note's](#using-calculatrice-inside-notes)
9. [Security & privacy](#security--privacy)
10. [Languages](#languages)
11. [Troubleshooting / FAQ](#troubleshooting--faq)
12. [Building from source](#building-from-source)
13. [Credits](#credits)

### What is Calculatrice?

Calculatrice (repository **calculette_vault**) is a single-app stealth launcher based on [LiveContainer](https://github.com/LiveContainer/LiveContainer).

When opened, it is **only a calculator**: there is no menu, no tab bar and nothing suspicious. It is a fully working calculator in the iOS 26 style.

Behind the calculator, **one hidden app** (an `.ipa` you choose) is ready to start instantly with your secret code.

### How it works

| You type on the calculator | What happens |
|---|---|
| Any normal calculation | It is calculated, like a real calculator |
| **App code + `=`** | The display clears and the **hidden app launches immediately**, full screen |
| **Admin code + `=`** | The secret **Administration** panel opens |

Every time the app is closed and reopened, it **always comes back to the calculator**.

### Features

#### 🧮 Decoy calculator
- **iOS 26-style calculator, fully working:** chained operations, percentages, sign change, swipe to delete a digit, local history of real calculations.
- **Light, dark or automatic** theme.
- **Adapts to every screen**, from iPhone SE to iPad Pro 13", in portrait and landscape.

#### 🔐 Two secret codes
- **App code:** launches the hidden app directly. No menu is ever shown.
- **Admin code:** opens the Administration panel.
- You choose the length of each code during setup.
- The codes are stored securely (Keychain).

#### 📦 One hidden app
- Import **one `.ipa` / `.tipa`** from Files or a **direct URL**.
- The app is **pre-signed when it is imported**, so "App code + =" launches it instantly.
- **Test direct launch now**, **Replace with another .ipa**, **Replace from a direct URL**, **Delete the hidden app** (with or without its data).
- **Advanced app options:** container and tweaks.

#### ✍️ Signing on device, without a computer
- **JIT-less certificate:** import a `.p12`, or fetch it **automatically from SideStore / AltStore**. "Refresh from SideStore" opens SideStore, which **sends you back to Calculatrice automatically** with the certificate.
- **"Take Note's certificate"** when Calculatrice runs inside Note's.
- **JIT-Less diagnostic** to check that everything works.
- A warning appears if the certificate does not belong to the same account as Note's.

#### 🧩 Extensions & data
- **Tweaks** (`.dylib`, `.deb`, `.framework`).
- **Backups & data.**
- **34 languages**, translated in the app (works offline).
- **Support** (Ko-fi) and **GitHub** buttons at the bottom of the Administration panel.

### Requirements

| | Minimum |
|---|---|
| iOS / iPadOS | **15.0** or later (iOS 26 look on every version) |
| Devices | Every iPhone and iPad that runs iOS 15, from iPhone SE to iPad Pro 13" |
| Sideloading | [SideStore](https://sidestore.io) (recommended), AltStore, or a developer certificate |
| Or | Inside **[Note's](https://github.com/anonymousdev-1/Note-s)** (nested LiveContainer) |

### Installation

#### Standalone, with SideStore (recommended)
1. Download **`Calculatrice.ipa`** from [the latest release](https://github.com/anonymousdev-1/calculette_vault/releases/latest).
2. SideStore › **My Apps** › **+** › choose `Calculatrice.ipa`. Choose **Keep extensions** if asked.
3. Open Calculatrice.

#### Inside Note's
1. Install [Note's](https://github.com/anonymousdev-1/Note-s) and set up its certificate.
2. In Note's, add `Calculatrice.ipa` like any other app.
3. Launch it from the Note's home screen.

> ℹ️ **Bundle ID:** `com.anonymousdev-1.calculette-vault`. Versions before 1.2.3 used `com.calcvault.calculatrice`. The new version installs as a separate app: you will create your codes again and import your hidden app again.

### First setup
1. On first launch, Calculatrice asks you to create your **App code** (step 1), then your **Admin code** (step 2). Choose the length of each one.
2. Type **Admin code + `=`** to open **Administration**.
3. **Certificate:** under *JIT-Less certificate*, fetch it from SideStore or import a `.p12`. Inside Note's, tap **Take Note's certificate**.
4. **Hidden app:** import your `.ipa` (from a file or a URL). Wait for the pre-signing to finish.
5. Tap **Test direct launch now** to check it.
6. Tap **Calculatrice** (top right) to go back to the decoy.

### Daily use
- Open Calculatrice: you see the calculator.
- Type **App code** then **`=`**: your app opens.
- Need to change something? Type **Admin code** then **`=`**.

### Using Calculatrice inside Note's
Calculatrice detects when it runs inside Note's:
- it **uses Note's certificate** (same account, so signing works);
- the button **"Take Note's certificate"** refreshes it at any time;
- the bundle ID check is adapted, so there is no false alarm.

### Security & privacy
- **No analytics, no tracking, no account.**
- The codes are stored in the **Keychain**; the hidden app lives in its **own container**.
- Reopening the app **always** shows the calculator first.
- A real calculator that really works: it looks like a calculator because it is one.

### Languages
Français (default), English, Deutsch, Español, Italiano, Português (Brasil), Português (Portugal), Nederlands, Polski, Русский, Українська, Türkçe, العربية, 简体中文, 繁體中文, 日本語, 한국어, Català, Svenska, Dansk, Norsk, Suomi, Čeština, Slovenčina, Hrvatski, Română, Magyar, Ελληνικά, עברית, हिन्दी, ไทย, Tiếng Việt, Bahasa Indonesia, Bahasa Melayu.

### Troubleshooting / FAQ

<details>
<summary><b>"The code signature is invalid"</b></summary>

Open Administration › *JIT-Less certificate* and fetch the certificate again (from SideStore, or from Note's if nested). Then check the **JIT-Less diagnostic**. If a warning says the certificate is not from the same account as Note's, refresh both apps from the same SideStore account.
</details>

<details>
<summary><b>"App code + =" does nothing</b></summary>

No hidden app is imported yet, or its pre-signing is not finished. Open Administration and check the *Hidden app* section.
</details>

<details>
<summary><b>I forgot my codes</b></summary>

There is no back door. Delete and reinstall Calculatrice.
</details>

<details>
<summary><b>Can I hide several apps?</b></summary>

Calculatrice hides **one** app, on purpose (instant launch, no menu). To run many apps, use [Note's](https://github.com/anonymousdev-1/Note-s).
</details>

### Building from source
Requirements: macOS with **Xcode 26**.
```bash
git clone https://github.com/anonymousdev-1/calculette_vault.git
cd calculette_vault
.github/prepare_dependencies.sh
xcodebuild -project calculette_vault.xcodeproj -scheme calculette_vault \
  -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO
```
The GitHub Actions workflow `.github/workflows/build.yml` produces an unsigned `Calculatrice.ipa`.

### Credits
- [**LiveContainer**](https://github.com/LiveContainer/LiveContainer) by Duy Tran (khanhduytran0) and contributors (AGPL-3.0).
- [SideStore](https://sidestore.io), [ZSign](https://github.com/zhlynn/zsign), [litehook](https://github.com/opa334/litehook), OpenSSL.
- Design, Calculatrice features and translations: **anonymousdev-1**.

---

## 🇫🇷 Français

### Sommaire
1. [Qu'est-ce que Calculatrice ?](#quest-ce-que-calculatrice-)
2. [Comment ça marche](#comment-ça-marche)
3. [Fonctionnalités](#fonctionnalités)
4. [Configuration requise](#configuration-requise)
5. [Installation](#installation-1)
6. [Première configuration](#première-configuration)
7. [Utilisation au quotidien](#utilisation-au-quotidien)
8. [Calculatrice dans Note's](#calculatrice-dans-notes)
9. [Sécurité & confidentialité](#sécurité--confidentialité)
10. [Langues](#langues)
11. [Dépannage / FAQ](#dépannage--faq)
12. [Compiler soi-même](#compiler-soi-même)
13. [Crédits](#crédits)

### Qu'est-ce que Calculatrice ?

Calculatrice (dépôt **calculette_vault**) est un lanceur furtif mono-application basé sur [LiveContainer](https://github.com/LiveContainer/LiveContainer).

À l'ouverture, ce n'est **qu'une calculatrice** : pas de menu, pas d'onglets, rien de suspect. C'est une calculatrice complète et fonctionnelle, façon iOS 26.

Derrière elle, **une app cachée** (un `.ipa` de votre choix) est prête à démarrer instantanément avec votre code secret.

### Comment ça marche

| Vous tapez sur la calculatrice | Ce qui se passe |
|---|---|
| Un calcul normal | Il est calculé, comme sur une vraie calculatrice |
| **Code App + `=`** | L'affichage s'efface et l'**app cachée se lance immédiatement**, en plein écran |
| **Code Admin + `=`** | Le panneau secret **Administration** s'ouvre |

À chaque fermeture puis réouverture, l'app **revient toujours sur la calculatrice**.

### Fonctionnalités

#### 🧮 Calculatrice leurre
- **Calculatrice façon iOS 26, 100 % fonctionnelle :** opérations enchaînées, pourcentages, changement de signe, glisser pour effacer un chiffre, historique local des vrais calculs.
- Thème **clair, sombre ou automatique**.
- **S'adapte à tous les écrans**, de l'iPhone SE à l'iPad Pro 13", en portrait et en paysage.

#### 🔐 Deux codes secrets
- **Code App :** lance directement l'app cachée. Aucun menu ne s'affiche jamais.
- **Code Admin :** ouvre le panneau Administration.
- Vous choisissez la longueur de chaque code à la configuration.
- Les codes sont stockés de façon sécurisée (trousseau iOS).

#### 📦 Une app cachée
- Import d'**un seul `.ipa` / `.tipa`** depuis Fichiers ou une **URL directe**.
- L'app est **pré-signée dès l'import** : « Code App + = » la lance instantanément.
- **Tester le lancement direct maintenant**, **Remplacer par un autre fichier .ipa**, **Remplacer depuis une URL directe**, **Supprimer l'application masquée** (avec ou sans ses données).
- **Options avancées de l'app :** conteneur et tweaks.

#### ✍️ Signature locale, sans ordinateur
- **Certificat JIT-Less :** import d'un `.p12`, ou récupération **automatique depuis SideStore / AltStore**. « Actualiser depuis SideStore » ouvre SideStore, qui **vous renvoie automatiquement dans Calculatrice** avec le certificat.
- **« Reprendre le certificat de Note's »** quand Calculatrice tourne dans Note's.
- **Diagnostic JIT-Less** pour vérifier que tout fonctionne.
- Un avertissement s'affiche si le certificat n'appartient pas au même compte que Note's.

#### 🧩 Extensions & données
- **Tweaks** (`.dylib`, `.deb`, `.framework`).
- **Sauvegardes & données.**
- **34 langues**, traduites dans l'app (fonctionne hors ligne).
- Boutons **Ko-fi** (soutien) et **GitHub** en bas du panneau Administration.

### Configuration requise

| | Minimum |
|---|---|
| iOS / iPadOS | **15.0** ou plus récent (look iOS 26 sur toutes les versions) |
| Appareils | Tous les iPhone et iPad sous iOS 15, de l'iPhone SE à l'iPad Pro 13" |
| Sideload | [SideStore](https://sidestore.io) (recommandé), AltStore ou certificat développeur |
| Ou | Dans **[Note's](https://github.com/anonymousdev-1/Note-s)** (LiveContainer imbriqué) |

### Installation

#### Seule, avec SideStore (recommandé)
1. Téléchargez **`Calculatrice.ipa`** depuis [la dernière version](https://github.com/anonymousdev-1/calculette_vault/releases/latest).
2. SideStore › **Mes apps** › **+** › choisissez `Calculatrice.ipa`. Choisissez **Garder les extensions** si la question est posée.
3. Ouvrez Calculatrice.

#### Dans Note's
1. Installez [Note's](https://github.com/anonymousdev-1/Note-s) et configurez son certificat.
2. Dans Note's, ajoutez `Calculatrice.ipa` comme n'importe quelle app.
3. Lancez-la depuis l'écran d'accueil de Note's.

> ℹ️ **Identifiant (bundle ID) :** `com.anonymousdev-1.calculette-vault`. Les versions antérieures à la 1.2.3 utilisaient `com.calcvault.calculatrice`. La nouvelle version s'installe comme une app distincte : vous recréerez vos codes et réimporterez votre app cachée.

### Première configuration
1. Au premier lancement, Calculatrice vous demande de créer votre **Code App** (étape 1), puis votre **Code Admin** (étape 2). Choisissez la longueur de chacun.
2. Tapez **Code Admin + `=`** pour ouvrir **Administration**.
3. **Certificat :** dans *Certificat JIT-Less*, récupérez-le depuis SideStore ou importez un `.p12`. Dans Note's, touchez **Reprendre le certificat de Note's**.
4. **App cachée :** importez votre `.ipa` (fichier ou URL). Attendez la fin de la pré-signature.
5. Touchez **Tester le lancement direct maintenant** pour vérifier.
6. Touchez **Calculatrice** (en haut à droite) pour revenir au leurre.

### Utilisation au quotidien
- Ouvrez Calculatrice : vous voyez la calculatrice.
- Tapez **Code App** puis **`=`** : votre app s'ouvre.
- Besoin de changer quelque chose ? Tapez **Code Admin** puis **`=`**.

### Calculatrice dans Note's
Calculatrice détecte quand elle tourne dans Note's :
- elle **utilise le certificat de Note's** (même compte, donc la signature fonctionne) ;
- le bouton **« Reprendre le certificat de Note's »** le met à jour à tout moment ;
- la vérification de l'identifiant est adaptée, donc pas de fausse alerte.

### Sécurité & confidentialité
- **Aucune statistique, aucun pistage, aucun compte.**
- Les codes sont stockés dans le **trousseau iOS** ; l'app cachée vit dans **son propre conteneur**.
- La réouverture affiche **toujours** la calculatrice en premier.
- Une vraie calculatrice qui fonctionne vraiment : elle ressemble à une calculatrice parce que c'en est une.

### Langues
Français (par défaut), English, Deutsch, Español, Italiano, Português (Brasil), Português (Portugal), Nederlands, Polski, Русский, Українська, Türkçe, العربية, 简体中文, 繁體中文, 日本語, 한국어, Català, Svenska, Dansk, Norsk, Suomi, Čeština, Slovenčina, Hrvatski, Română, Magyar, Ελληνικά, עברית, हिन्दी, ไทย, Tiếng Việt, Bahasa Indonesia, Bahasa Melayu.

### Dépannage / FAQ

<details>
<summary><b>« La signature du code n'est pas valide »</b></summary>

Ouvrez Administration › *Certificat JIT-Less* et récupérez à nouveau le certificat (depuis SideStore, ou depuis Note's si imbriquée). Vérifiez ensuite le **Diagnostic JIT-Less**. Si un avertissement indique que le certificat n'est pas du même compte que Note's, rafraîchissez les deux apps depuis le même compte SideStore.
</details>

<details>
<summary><b>« Code App + = » ne fait rien</b></summary>

Aucune app cachée n'est encore importée, ou sa pré-signature n'est pas terminée. Ouvrez Administration et vérifiez la section *Application unique masquée*.
</details>

<details>
<summary><b>J'ai oublié mes codes</b></summary>

Il n'existe aucune porte dérobée. Supprimez et réinstallez Calculatrice.
</details>

<details>
<summary><b>Puis-je cacher plusieurs apps ?</b></summary>

Calculatrice cache **une seule** app, volontairement (lancement instantané, aucun menu). Pour plusieurs apps, utilisez [Note's](https://github.com/anonymousdev-1/Note-s).
</details>

### Compiler soi-même
Prérequis : macOS avec **Xcode 26**.
```bash
git clone https://github.com/anonymousdev-1/calculette_vault.git
cd calculette_vault
.github/prepare_dependencies.sh
xcodebuild -project calculette_vault.xcodeproj -scheme calculette_vault \
  -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO
```
Le workflow GitHub Actions `.github/workflows/build.yml` produit une `Calculatrice.ipa` non signée.

### Crédits
- [**LiveContainer**](https://github.com/LiveContainer/LiveContainer) de Duy Tran (khanhduytran0) et ses contributeurs (AGPL-3.0).
- [SideStore](https://sidestore.io), [ZSign](https://github.com/zhlynn/zsign), [litehook](https://github.com/opa334/litehook), OpenSSL.
- Design, fonctionnalités de Calculatrice et traductions : **anonymousdev-1**.

---

<div align="center">

**Other apps / Autres apps :** [Note's](https://github.com/anonymousdev-1/Note-s) · [calcul'ette](https://github.com/anonymousdev-1/calcul-ette)

If you like Calculatrice, you can support its development ❤️ / Si Calculatrice vous plaît, vous pouvez soutenir son développement ❤️

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T6S12AUCBR)

</div>
