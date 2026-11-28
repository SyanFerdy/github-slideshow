# TrendPullbackEA : robot de trading MT5

Le robot suit la tendance et entre sur un repli. Il ouvre au maximum une position à la fois par symbole.

## Règles du robot
| Élément | Règle |
|---|---|
| **Tendance** (H4) | EMA 50 au-dessus de l'EMA 200 : achats seulement. EMA 50 en dessous : ventes seulement |
| **Signal** (H1) | La bougie revient toucher l'EMA 20, puis clôture du côté de la tendance. Bougie dans le bon sens et RSI 14 au-dessus de 50 (achat) ou en dessous de 50 (vente) |
| **Stop loss** | 1,5 × ATR(14) en H1 |
| **Take profit** | 2 × la distance du stop loss |
| **Taille de position** | Calculée pour risquer **1 % du solde** (8,50 $ sur 850 $) |
| **Break-even** | Le stop passe au prix d'entrée quand le gain atteint 1 R |
| **Protections** | Arrêt pour la journée si la perte du jour atteint 3 %. 2 trades par jour au maximum. Horaires 8 h-20 h (heure serveur). Filtre de spread. Aucun nouveau trade le vendredi après 16 h |

Si le stop est trop large pour votre capital, le robot **ne trade pas**, même au lot minimum. C'est souvent le cas sur l'or avec 850 $.

## Installation
1. Dans MT5 : **Fichier > Ouvrir le dossier des données**, puis `MQL5\Experts\`. Copiez-y `TrendPullbackEA.mq5`.
2. Ouvrez le fichier dans **MetaEditor** (touche F4 depuis MT5) et appuyez sur **F7** pour compiler. Il ne doit y avoir aucune erreur.
3. Dans MT5, l'EA apparaît dans **Navigateur > Expert Advisors**.

## Étape 1 : backtest (obligatoire)
1. Ouvrez **Affichage > Testeur de stratégie** (Ctrl+R) et choisissez `TrendPullbackEA`.
2. Réglez le symbole sur EURUSD, la période sur H1, le modèle sur **« Chaque tick basé sur des ticks réels »** et les dates sur au moins 2 à 3 ans.
3. Mettez un dépôt de 850 USD et un levier de 1:200.
4. Regardez le **drawdown maximal**, le **facteur de profit** (au moins 1,3 souhaité) et le **nombre de trades** (au moins 100 pour que le résultat soit significatif).
5. Testez aussi GBPUSD et USDJPY. Si les résultats sont mauvais, **n'utilisez pas le robot en réel**.

## Étape 2 : démo (au moins 4 semaines)
1. Ouvrez un **compte démo MT5** chez Axi.
2. Attachez l'EA au graphique **H1** de chaque symbole, avec un graphique par symbole.
3. Cochez « Autoriser le trading algorithmique » et activez le bouton **Algo Trading** dans la barre d'outils.
4. MT5 doit rester ouvert en permanence : PC allumé, ou un VPS (par exemple le VPS MetaQuotes intégré à MT5).

## Étape 3 : réel (seulement si la démo est concluante)
- Gardez `InpRiskPercent` à 1 % au maximum au début.
- Ne montez pas le risque pour « rattraper » des pertes.

## Avertissement
Ce robot n'est pas une garantie de gain. Les résultats passés, en backtest comme en démo, ne préjugent pas des résultats futurs. Le trading avec effet de levier peut entraîner la perte de tout le capital.
