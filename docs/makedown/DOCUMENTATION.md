# ElectraDesk — Documentation

Cette documentation a été **découpée en plusieurs fichiers** pour être plus lisible et maintenable.

➡️ Commence par: `INDEX.md`


### 5.3 Création de l'installateur (Inno Setup)

1. Installer Inno Setup 6.x
2. Ouvrir `installer/setup.iss`
3. Compiler (Build → Compile)

**Sortie :** `dist/ElectraDesk-Setup-1.0.0.exe`

### 5.4 Comportement de l'installateur

- **Installation** : copie des fichiers dans `Program Files\ElectraDesk`
- **Données** : créées dans `C:\ProgramData\ElectraDesk\` au premier lancement
- **Désinstallation** :
  - Ouverture du questionnaire de feedback (HTML)
  - Suppression de l’application
  - Suppression de `C:\ProgramData\ElectraDesk\`

---

## 6. Configuration

### 6.1 Variables d'environnement (.env)

| Variable | Description | Obligatoire |
|----------|-------------|-------------|
| `GOOGLE_CLIENT_ID` | Client ID pour Google Drive | Non |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD` | SMTP pour envoi d’emails | Non |
| `SENDGRID_API_KEY` | Clé SendGrid (alternative) | Non |

### 6.2 Configuration Formspree (feedback désinstallation)

1. Créer un formulaire sur [formspree.io](https://formspree.io)
2. Noter l’ID du formulaire
3. Modifier `installer/uninstall_survey.html` : remplacer `YOUR_FORM_ID` par cet ID
4. Les réponses seront envoyées à l’email associé au compte Formspree

---

## 7. Base de données

### 7.1 Tables principales

- **Categories**, **Products**, **ProductImages**, **ProductSerialNumbers**
- **StockMovements**, **InventoryCounts**
- **Clients**, **Suppliers**, **Employees**, **Users**
- **Sales**, **SaleItems**, **CreditSales**
- **CashSessions**, **CashMovements**
- **AuditLog**, **Settings**, **DailyReportLog**
- **Promotions**, **LoyaltyTransactions**
- **PurchaseOrders**, **PurchaseOrderItems**
- **Expenses**, **Warehouses**

### 7.2 Sauvegarde

- **Paramètres → Sauvegarde** : export manuel de la base
- Restauration : import du fichier .db exporté

---

## 8. Sécurité

- Mots de passe hashés (SHA256)
- Rôles utilisateur (ADMIN, etc.)
- Stockage des credentials SMTP via `flutter_secure_storage`
- Données locales uniquement (pas de cloud obligatoire)

---

## 9. Dépannage

| Problème | Solution |
|----------|----------|
| Erreur au démarrage | Vérifier que la base existe dans `C:\ProgramData\ElectraDesk\` |
| Export Excel échoue | Vérifier les droits en écriture sur le dossier de destination |
| Email non envoyé | Vérifier la configuration SMTP et les paramètres du rapport |
| Clavier virtuel ne s’affiche pas | Vérifier Paramètres → Clavier : "Clavier virtuel" sélectionné |
| Données perdues après désinstallation | Normal : la désinstallation supprime toutes les données. Faire une sauvegarde avant. |

---

## Références

- [Flutter](https://flutter.dev)
- [Drift](https://drift.simonbinder.eu)
- [Riverpod](https://riverpod.dev)
- [Inno Setup](https://jrsoftware.org/isinfo.php)
