# Yaar Prix — MVP

Application web mobile (une seule page, sans serveur) pour les producteurs du Burkina Faso.
« Yaar » veut dire « marché » en mooré.

## Le problème

- La récolte est concentrée en octobre-novembre : les prix sont au plus bas, et beaucoup de
  producteurs vendent vite par besoin d'argent, puis rachètent plus cher à la soudure (juin-août).
- Les prix varient fortement d'un marché à l'autre, mais le producteur ne le sait pas : il dépend
  du commerçant qui vient au village.
- Les services d'information existants (SIM de la SONAGESS, bulletins PAM, SMS) publient des prix
  avec 5 à 7 jours de retard, sous forme de bulletins mensuels peu lisibles pour un producteur.
- Les pertes au stockage (insectes, humidité) poussent à vendre tôt, alors que les sacs triple
  fond (PICS) les réduisent fortement.

## Ce que fait le MVP

| Onglet | Fonction |
|---|---|
| **Prix** | Médiane des prix signalés sur 21 jours, par produit et par marché, en FCFA/kg et par sac. Met en avant le marché le plus cher, l'écart entre marchés et les prix à confirmer. |
| **Signaler** | N'importe qui signale un prix vu au marché (unités locales : kg, tine, sac de 50 ou 100 kg), converti en FCFA/kg. |
| **Stocker** | Calculateur « vendre maintenant ou stocker ? » : gain net par mois de vente, avec pertes et coût des sacs PICS. |
| **Annonces** | Les producteurs et coopératives publient leurs stocks ; les acheteurs les appellent directement. |

8 produits (maïs, mil, sorgho, riz paddy, niébé, arachide, sésame, soja) et 18 marchés.

## Lancer

Ouvrir `index.html` dans un navigateur (fonctionne hors ligne, données gardées sur le téléphone).
`app.html` est la même page, au format des artifacts claude.ai, où les prix sont partagés entre utilisateurs.

## Limites connues (à traiter après le MVP)

- Les prix affichés quand personne n'a encore signalé sont des **exemples fictifs** (clairement marqués).
- L'indice saisonnier du calculateur est indicatif ; à caler sur les séries SONAGESS / PAM.
- Pas encore de modération ni de vérification des signalements (prévoir : vote « confirmé », agents relais).

## Étapes suivantes

1. Canal **USSD / SMS / message vocal en mooré, dioula et fulfuldé** pour les producteurs sans smartphone.
2. Backend partagé (ex. Supabase/Firebase) + PWA installable hors ligne.
3. Import automatique des bulletins SONAGESS pour avoir une base de prix de référence.
4. Partenariats : coopératives, Chambres régionales d'agriculture, opérateurs Orange Money / Moov Money.
