# Expense Manager : confidentialité

*[In English below](#expense-manager-privacy).* Mis à jour le 30 décembre 2026.

Expense Manager est une application de comptes personnels pour téléphone, faite par une personne, gratuite et sans
publicité. Elle n'a pas de serveur : son auteur ne reçoit rien de ce que vous y écrivez, et ne peut rien en voir.

## Ce qui reste sur votre téléphone

Vos comptes, vos opérations, vos budgets et vos réglages sont dans un fichier chiffré sur votre téléphone. L'application n'a
ni compte à créer, ni mesure d'audience, ni publicité, ni rapport d'erreur envoyé à quelqu'un.

Un rappel qui attend son heure est confié au téléphone, en dehors de ce fichier : le nom de l'échéance et sa date. Le montant
n'y est que si vous demandez à le montrer.

## Ce que l'application contacte

| Adresse | Pour quoi | Ce qui est envoyé |
|---|---|---|
| `api.frankfurter.dev` | Les taux de change publics | Les codes de vos monnaies et celui de l’euro, la source du taux et des dates. Jamais un montant |
| `www.googleapis.com` | Votre Google Drive, seulement si vous le connectez | Vos sauvegardes, chiffrées |

Comme pour toute connexion, ces services voient l'adresse internet de votre téléphone.

## Google Drive, si vous le connectez

- **À quoi il sert.** À garder vos sauvegardes dans votre propre Google Drive, et à les y reprendre. À rien d'autre.
- **Ce que l'application peut voir.** Seulement les fichiers qu'elle y a mis elle-même (autorisation `drive.file`). Elle ne
  voit aucun de vos autres fichiers. Elle lit aussi l'adresse de votre compte Google, pour vous l'afficher ; cette adresse
  reste sur votre téléphone.
- **Ce qui est envoyé.** Des sauvegardes chiffrées sur le téléphone avec votre phrase secrète avant de partir. Ni Google ni
  l'auteur de l'application ne peuvent les lire. À côté de chaque fichier : sa date, le modèle du téléphone et un
  identifiant tiré au hasard pour cette installation.
- **Qui y a accès.** Vous. L'application ne transmet, ne vend et n'utilise pour personne ce qu'elle reçoit de Google : ni à
  des tiers, ni pour de la publicité, ni pour entraîner un modèle.
- **Combien de temps.** Les dix dernières sauvegardes de votre téléphone sont gardées. Les plus anciennes vont à la corbeille
  de Google Drive, qui les efface après 30 jours. Vous pouvez en supprimer dans l'application ou dans Google Drive.
- **Pour arrêter.** « Déconnecter » dans l'application : le compte et la clé sont oubliés, et plus rien ne part. Pour retirer
  aussi l'autorisation : <https://myaccount.google.com/connections>. Vos fichiers restent dans votre Google Drive tant que
  vous ne les supprimez pas.

L'utilisation par Expense Manager des informations reçues des API Google respecte les
[règles de Google sur les données utilisateur](https://developers.google.com/terms/api-services-user-data-policy), y compris
les exigences d'usage limité.

## Effacer vos données

Désinstaller l'application efface ce qu'elle garde sur le téléphone, si vous ne demandez pas à Android de le conserver. Les
sauvegardes que vous avez faites restent là où vous les avez mises.

## Une question

Écrivez-la ici : <https://github.com/tmessaoudi-official/expense-manager/issues>. Cette page est publique : n'y mettez rien
de personnel.

---

# Expense Manager: privacy

Updated on 30 December 2026.

Expense Manager is a personal finance app for phones, made by one person, free and without advertising. It has no server: its
author receives nothing of what you write in it, and can see none of it.

## What stays on your phone

Your accounts, transactions, budgets and settings are in an encrypted file on your phone. The app has no account to create,
no analytics, no advertising and no crash report sent to anyone.

A reminder that waits for its hour is handed to the phone, outside that file: the name of what is due and its date. The amount
is there only if you ask to show it.

## What the app contacts

| Address | What for | What is sent |
|---|---|---|
| `api.frankfurter.dev` | Public exchange rates | The codes of your currencies and that of the euro, the source of the rate and dates. Never an amount |
| `www.googleapis.com` | Your Google Drive, only if you connect it | Your backups, encrypted |

As with any connection, these services see the internet address of your phone.

## Google Drive, if you connect it

- **What it is for.** To keep your backups in your own Google Drive, and to bring them back from there. Nothing else.
- **What the app can see.** Only the files it put there itself (the `drive.file` permission). It sees none of your other
  files. It also reads the address of your Google account, to show it to you; that address stays on your phone.
- **What is sent.** Backups that were encrypted on the phone with your passphrase before they left it. Neither Google nor the
  author of the app can read them. Beside each file: its date, the model of the phone and an identifier drawn at random for
  this install.
- **Who has access.** You. The app does not pass on, sell or use for anyone what it receives from Google: not to third
  parties, not for advertising, not to train a model.
- **For how long.** The last ten backups of your phone are kept. Older ones go to the trash of Google Drive, which erases them
  after 30 days. You can delete some in the app or in Google Drive.
- **To stop.** "Disconnect" in the app: the account and the key are forgotten, and nothing more is sent. To take back the
  permission too: <https://myaccount.google.com/connections>. Your files stay in your Google Drive until you delete them.

Expense Manager's use of information received from Google APIs adheres to the
[Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including the
Limited Use requirements.

## Erasing your data

Uninstalling the app erases what it keeps on the phone, unless you ask Android to keep it. The backups you made stay where you
put them.

## A question

Write it here: <https://github.com/tmessaoudi-official/expense-manager/issues>. That page is public: put nothing personal in
it.
