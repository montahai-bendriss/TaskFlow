# TaskFlow

TaskFlow est une application mobile développée avec le framework Flutter pour le frontend et Node.js/Express pour le backend, conçue pour aider les utilisateurs à gérer leurs tâches efficacement.

## Fonctionnalités

* Authentification utilisateur (Inscription, Connexion, Déconnexion)
* Gestion des tâches (Créer, Lire, Mettre à jour, Supprimer)
* Vue Calendrier des tâches
* Statistiques de base sur les tâches (Terminées vs En attente, décompte par Catégorie/Priorité)

## Prérequis

Avant de commencer, assurez-vous d'avoir installé les éléments suivants :

* **Node.js & npm :** Pour exécuter le backend. Vous pouvez télécharger Node.js sur [nodejs.org](https://nodejs.org/). npm est inclus avec Node.js.
* **MongoDB :** Une instance de base de données MongoDB est nécessaire pour que le backend puisse stocker les données des tâches. Vous pouvez installer MongoDB localement ou utiliser un service cloud comme MongoDB Atlas.
* **Flutter SDK :** Pour exécuter l'application mobile. Suivez le guide d'installation sur [flutter.dev](https://flutter.dev/docs/get-started/install).
* **Un IDE compatible Flutter :** Tel que VS Code, Android Studio ou IntelliJ IDEA, avec les plugins Flutter et Dart installés.
* **Un appareil mobile ou un émulateur/simulateur :** Pour exécuter l'application Flutter.

## Démarrage

Suivez ces étapes pour faire fonctionner l'application TaskFlow sur votre machine locale.

### 1. Configuration et exécution du Backend

1.  Naviguez vers le répertoire de votre projet backend dans votre terminal. (par exemple, `cd taskflow_backend`)
2.  Installez les dépendances du backend :
    ```bash
    npm install
    ```
3.  **Modifier le fichier `.env`** à la racine de votre répertoire backend. Ce fichier stockera vos variables d'environnement. Modifier les variables suivantes, en remplaçant les valeurs d'espace réservé :
    ```env
    PORT=5000 # Ou le port souhaité
    MONGO_URI=votre_chaine_de_connexion_mongodb # Votre chaîne de connexion MongoDB
    JWT_SECRET=votre_cle_secrete_jwt # Une clé secrète forte et aléatoire pour JWT
    ```
    * Votre chaîne de connexion MongoDB ressemblera à `mongodb://localhost:27017/taskflow` pour une instance locale ou une chaîne de connexion fournie par MongoDB Atlas.
4.  Démarrez le serveur backend :
    ```bash
    node src/app.js
    ```
    Le serveur backend devrait démarrer et écouter sur le port spécifié dans votre fichier `.env` (par exemple, `http://localhost:5000`).

### 2. Configuration et exécution du Frontend

1.  Naviguez vers le répertoire de votre projet frontend (Flutter) dans votre terminal. (par exemple, `cd taskflow_front`)
2.  Récupérez les dépendances Flutter :
    ```bash
    flutter pub get
    ```
3.  Assurez-vous qu'un appareil mobile ou un émulateur/simulateur est connecté et en cours d'exécution.
4.  Exécutez l'application Flutter :
    ```bash
    flutter run
    ```
    L'application se compilera et se lancera sur votre appareil/émulateur connecté.

## Notes Importantes

* L'application frontend est configurée pour communiquer avec un backend exécuté localement. Si votre backend s'exécute sur une adresse IP ou un port différent, vous devrez mettre à jour la classe `ApiService` dans votre projet Flutter (`lib/services/api_service.dart`) pour qu'elle pointe vers la bonne URL du backend. (Il est supposé pointer vers `http://localhost:5000` par défaut selon les pratiques courantes).
* Le serveur backend **doit être en cours d'exécution** avant de démarrer l'application frontend, sinon l'application ne pourra pas authentifier les utilisateurs ni récupérer les données des tâches.