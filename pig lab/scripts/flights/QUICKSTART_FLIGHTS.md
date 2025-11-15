### 1. Data Preparation
```powershell
# Copier les fichiers dans le conteneur
docker cp "PIG\data\flights\sample_flights.csv" hadoop-master:/tmp/
docker cp "PIG\scripts\flights\" hadoop-master:/tmp/scripts/
```
### 2. Config
```bash
docker exec -it hadoop-master bash
bash /tmp/scripts/flights/setup_flights.sh
```
### 3. Analysis
```bash
pig -x mapreduce /tmp/scripts/flights/f01_top_airports.pig
pig -x mapreduce /tmp/scripts/flights/f05_popular_routes.pig
```
### 4. Verify results
```bash
bash /tmp/scripts/flights/verify_flights.sh
```
---
## Available analysis

| Script | Analyse | Résultat HDFS |
|--------|---------|---------------|
| `f01_top_airports.pig` | Top 20 aéroports | `pigout/flights/top20_airports/` |
| `f02_carrier_popularity.pig` | Popularité transporteurs | `pigout/flights/carrier_popularity/` |
| `f03_delayed_flights.pig` | Proportion retards | `pigout/flights/delays_by_*` |
| `f04_carrier_delays.pig` | Retards transporteurs | `pigout/flights/carrier_delays_*` |
| `f05_popular_routes.pig` | Itinéraires fréquentés | `pigout/flights/popular_routes/` |

---
## Stop Containers
```bash
exit
```
```powershell
docker stop hadoop-master hadoop-slave1 hadoop-slave2
docker ps -a | grep hadoop
```
---

## download the complete dataset
Pour analyser toutes les années (1987-2008) :

1. **Visiter** : http://stat-computing.org/dataexpo/2009/the-data.html
2. **Télécharger** : Les fichiers CSV par année
3. **Placer** dans `PIG/data/flights/`
4. **Charger** dans HDFS avec le script setup
---
## Checklist
- [ ] Données sample_flights.csv copiées
- [ ] Scripts copiés dans le conteneur
- [ ] Setup exécuté
- [ ] Données dans HDFS
- [ ] Au moins une analyse exécutée
- [ ] Résultats vérifiés
- [ ] Conteneurs arrêtés
---
