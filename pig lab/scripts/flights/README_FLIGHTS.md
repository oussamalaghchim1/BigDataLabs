# ✈️ Air Flights Analysis with Apache PIG

## 📋 Overview

This project performs exploratory and summary analyses on a dataset of US domestic flights (1987–2008) using Apache PIG.  
Original dataset: http://stat-computing.org/dataexpo/2009/the-data.html

---

## 📊 Data Schema

### CSV format (29 columns)

| # | Column | Description | Type |
|---|--------|-------------|------|
| 1 | Year | Year (1987–2008) | int |
| 2 | Month | Month (1–12) | int |
| 3 | DayofMonth | Day of month (1–31) | int |
| 4 | DayOfWeek | Day of week (1=Mon, 7=Sun) | int |
| 5 | DepTime | Actual departure time (hhmm) | int |
| 6 | CRSDepTime | Scheduled departure time (hhmm) | int |
| 7 | ArrTime | Actual arrival time (hhmm) | int |
| 8 | CRSArrTime | Scheduled arrival time (hhmm) | int |
| 9 | UniqueCarrier | Carrier code | chararray |
| 10 | FlightNum | Flight number | int |
| 11 | TailNum | Aircraft tail number | chararray |
| 12 | ActualElapsedTime | Actual elapsed time (minutes) | int |
| 13 | CRSElapsedTime | Scheduled elapsed time (minutes) | int |
| 14 | AirTime | Air time (minutes) | int |
| 15 | ArrDelay | Arrival delay (minutes) | int |
| 16 | DepDelay | Departure delay (minutes) | int |
| 17 | Origin | Origin airport IATA code | chararray |
| 18 | Dest | Destination airport IATA code | chararray |
| 19 | Distance | Distance (miles) | int |
| 20 | TaxiIn | Taxi in time (minutes) | int |
| 21 | TaxiOut | Taxi out time (minutes) | int |
| 22 | Cancelled | Flight cancelled? (0/1) | int |
| 23 | CancellationCode | Cancellation reason (A/B/C/D) | chararray |
| 24 | Diverted | Flight diverted? (0/1) | int |
| 25 | CarrierDelay | Carrier-caused delay (minutes) | int |
| 26 | WeatherDelay | Weather delay (minutes) | int |
| 27 | NASDelay | NAS delay (minutes) | int |
| 28 | SecurityDelay | Security delay (minutes) | int |
| 29 | LateAircraftDelay | Late aircraft delay (minutes) | int |

---

## 🎯 Analyses to Perform

1. Top 20 airports by flight volume (arrivals + departures) — can be aggregated by day, week, month, year.  
2. Carrier popularity: flights per carrier by year, log-scale growth (base 10), ranking by median volume.  
3. Proportion of delayed flights (delay > 15 minutes) — by hour, day, week, month, year.  
4. Delay rates by carrier at multiple time granularities.  
5. Most frequent routes (airport origin–destination pairs) and frequency tables.

---

## 📂 Required Files

### Data files

```
PIG/data/flights/
├── sample_flights.csv      # Small sample for development/tests
└── README.md               # Data description
```

Note: For full data, download from the original source above.

### PIG scripts

```
PIG/scripts/flights/
├── README_FLIGHTS.md           # This file (English version)
├── flights_analysis.pig        # Full analysis pipeline
├── f01_top_airports.pig        # Top airports (configurable top-N)
├── f02_carrier_popularity.pig  # Carrier popularity analysis
├── f03_delayed_flights.pig     # Delayed flights proportion
├── f04_carrier_delays.pig      # Delay statistics per carrier
├── f05_popular_routes.pig      # Top routes
├── setup_flights.sh            # HDFS setup and ingestion
└── verify_flights.sh           # Result validation scripts
```

---

## 🚀 I. Setup and Data Ingestion

### 1. Copy files into the Hadoop container (Windows example)

```powershell
# copy sample data and scripts into the container
docker cp "PIG\data\flights\sample_flights.csv" hadoop-master:/tmp/
docker cp "PIG\scripts\flights\" hadoop-master:/tmp/scripts/
```

### 2. Load into HDFS

```bash
# enter the container
docker exec -it hadoop-master bash

# run provided setup script
bash /tmp/scripts/flights/setup_flights.sh
```

Or do it manually:

```bash
hdfs dfs -mkdir -p input/flights
hdfs dfs -put /tmp/sample_flights.csv input/flights/
hdfs dfs -ls input/flights/
hdfs dfs -cat input/flights/sample_flights.csv | head -5
```

---

## 📊 II. PIG Latin — Data Loading Example

```pig
-- Load flight data
flights = LOAD 'input/flights/sample_flights.csv'
    USING PigStorage(',')
    AS (
        year:int, month:int, day:int, day_of_week:int,
        dep_time:int, crs_dep_time:int, arr_time:int, crs_arr_time:int,
        carrier:chararray, flight_num:int, tail_num:chararray,
        actual_elapsed_time:int, crs_elapsed_time:int, air_time:int,
        arr_delay:int, dep_delay:int, origin:chararray, dest:chararray,
        distance:int, taxi_in:int, taxi_out:int, cancelled:int,
        cancellation_code:chararray, diverted:int, carrier_delay:int,
        weather_delay:int, nas_delay:int, security_delay:int,
        late_aircraft_delay:int
    );

-- Filter out cancelled flights
valid_flights = FILTER flights BY cancelled == 0;

-- Show a quick sample
sample = LIMIT valid_flights 5;
DUMP sample;
```

---

## 🎯 III. Query Examples

### Analysis 1 — Top 20 Airports by Volume

```pig
departures = FOREACH valid_flights GENERATE origin AS airport;
dep_grouped = GROUP departures BY airport;
dep_counts = FOREACH dep_grouped GENERATE group AS airport, COUNT(departures) AS dep_count;

arrivals = FOREACH valid_flights GENERATE dest AS airport;
arr_grouped = GROUP arrivals BY airport;
arr_counts = FOREACH arr_grouped GENERATE group AS airport, COUNT(arrivals) AS arr_count;

airport_traffic = JOIN dep_counts BY airport FULL OUTER, arr_counts BY airport;

airport_volumes = FOREACH airport_traffic GENERATE
    (dep_counts::airport IS NOT NULL ? dep_counts::airport : arr_counts::airport) AS airport,
    (dep_counts::dep_count IS NOT NULL ? dep_counts::dep_count : 0) AS departures,
    (arr_counts::arr_count IS NOT NULL ? arr_counts::arr_count : 0) AS arrivals,
    ((dep_counts::dep_count IS NOT NULL ? dep_counts::dep_count : 0) +
     (arr_counts::arr_count IS NOT NULL ? arr_counts::arr_count : 0)) AS total_flights;

sorted_airports = ORDER airport_volumes BY total_flights DESC;
top20_airports = LIMIT sorted_airports 20;

DUMP top20_airports;
STORE top20_airports INTO 'pigout/flights/top20_airports';
```

---

### Analysis 2 — Carrier Popularity

```pig
carrier_year = FOREACH valid_flights GENERATE year, carrier;
carrier_grouped = GROUP carrier_year BY (year, carrier);

carrier_volume = FOREACH carrier_grouped GENERATE
    FLATTEN(group) AS (year, carrier),
    COUNT(carrier_year) AS flight_count,
    LOG10(COUNT(carrier_year)) AS log_volume;

carrier_only = FOREACH carrier_volume GENERATE carrier, log_volume;
carrier_stats = GROUP carrier_only BY carrier;

carrier_median = FOREACH carrier_stats {
    sorted = ORDER carrier_only BY log_volume;
    GENERATE group AS carrier, AVG(carrier_only.log_volume) AS median_volume;
}

sorted_carriers = ORDER carrier_median BY median_volume DESC;

DUMP sorted_carriers;
STORE sorted_carriers INTO 'pigout/flights/carrier_popularity';
```

---

### Analysis 3 — Share of Delayed Flights

```pig
flights_with_delay_status = FOREACH valid_flights GENERATE
    year, month, day, arr_delay, (arr_delay > 15 ? 1 : 0) AS is_delayed;

by_year = GROUP flights_with_delay_status BY year;
delay_by_year = FOREACH by_year GENERATE
    group AS year,
    COUNT(flights_with_delay_status) AS total_flights,
    SUM(flights_with_delay_status.is_delayed) AS delayed_flights,
    (double)SUM(flights_with_delay_status.is_delayed) / COUNT(flights_with_delay_status) AS delay_proportion;

by_month = GROUP flights_with_delay_status BY (year, month);
delay_by_month = FOREACH by_month GENERATE
    FLATTEN(group) AS (year, month),
    COUNT(flights_with_delay_status) AS total_flights,
    SUM(flights_with_delay_status.is_delayed) AS delayed_flights,
    (double)SUM(flights_with_delay_status.is_delayed) / COUNT(flights_with_delay_status) AS delay_proportion;

sorted_delay_year = ORDER delay_by_year BY year;
DUMP sorted_delay_year;

STORE delay_by_year INTO 'pigout/flights/delays_by_year';
STORE delay_by_month INTO 'pigout/flights/delays_by_month';
```

---

### Analysis 4 — Delay Rates by Carrier

```pig
carrier_delays = FOREACH valid_flights GENERATE
    carrier, year, month, (arr_delay > 15 ? 1 : 0) AS is_delayed;

carrier_year_grouped = GROUP carrier_delays BY (carrier, year);
carrier_delay_stats = FOREACH carrier_year_grouped GENERATE
    FLATTEN(group) AS (carrier, year),
    COUNT(carrier_delays) AS total_flights,
    SUM(carrier_delays.is_delayed) AS delayed_flights,
    (double)SUM(carrier_delays.is_delayed) / COUNT(carrier_delays) AS delay_rate;

sorted_carrier_delays = ORDER carrier_delay_stats BY delay_rate DESC;

DUMP sorted_carrier_delays;
STORE sorted_carrier_delays INTO 'pigout/flights/carrier_delays';
```

---

### Analysis 5 — Most Frequent Routes

```pig
routes = FOREACH valid_flights GENERATE
    (origin < dest ? origin : dest) AS airport1,
    (origin < dest ? dest : origin) AS airport2,
    origin, dest;

routes_grouped = GROUP routes BY (airport1, airport2);

route_frequencies = FOREACH routes_grouped GENERATE
    FLATTEN(group) AS (airport1, airport2),
    COUNT(routes) AS flight_count;

sorted_routes = ORDER route_frequencies BY flight_count DESC;
top20_routes = LIMIT sorted_routes 20;

DUMP top20_routes;
STORE top20_routes INTO 'pigout/flights/popular_routes';
```

---

## 🔍 IV. Result Validation

### List all outputs

```bash
hdfs dfs -ls -R pigout/flights/
```

### View an output file

```bash
# Top 20 airports
hdfs dfs -cat pigout/flights/top20_airports/part-r-00000

# Popular routes (first 20)
hdfs dfs -cat pigout/flights/popular_routes/part-r-00000 | head -20
```

### Run verification script

```bash
bash /tmp/scripts/flights/verify_flights.sh
```

---

## 📥 V. Download Results to Windows

```powershell
# Copy results from HDFS to container /tmp, then to Windows
docker exec hadoop-master bash -c "hdfs dfs -get pigout/flights/* /tmp/"
docker cp hadoop-master:/tmp/top20_airports/. "PIG\output\flights\top20_airports\"
docker cp hadoop-master:/tmp/popular_routes/. "PIG\output\flights\popular_routes\"
```

---

## 📚 VI. Summary of Deliverables

| # | Analysis | Script | HDFS Output |
|---|---------|--------|-------------|
| 1 | Top Airports | `f01_top_airports.pig` | `pigout/flights/top20_airports/` |
| 2 | Carrier Popularity | `f02_carrier_popularity.pig` | `pigout/flights/carrier_popularity/` |
| 3 | Delayed Flights | `f03_delayed_flights.pig` | `pigout/flights/delays_by_*` |
| 4 | Carrier Delays | `f04_carrier_delays.pig` | `pigout/flights/carrier_delays/` |
| 5 | Popular Routes | `f05_popular_routes.pig` | `pigout/flights/popular_routes/` |

---

## 🛑 VII. Stopping Containers

```bash
# inside the container
exit
```

```powershell
# from Windows PowerShell
docker stop hadoop-master hadoop-slave1 hadoop-slave2
```

To restart later:

```powershell
docker start hadoop-master hadoop-slave1 hadoop-slave2
docker ps
```

---

## 🎓 VIII. Key Concepts

### FLATTEN
- Flattens nested structures (bags) into individual tuples.

### COGROUP vs JOIN
- JOIN pairs tuples by key.
- COGROUP groups multiple relations by key before further processing.

### Aggregate functions
- COUNT, SUM, AVG, LOG10, etc.

### Filtering and conditional expressions

```pig
valid_flights = FILTER flights BY cancelled == 0;
is_delayed = (arr_delay > 15 ? 1 : 0);
```

---

## ✅ Checklist

- [ ] CSV files prepared / downloaded
- [ ] Data loaded into HDFS (`input/flights/`)
- [ ] Schema validated (29 columns)
- [ ] Analysis 1 executed and results stored
- [ ] Analysis 2 executed and results stored
- [ ] Analysis 3 executed and results stored
- [ ] Analysis 4 executed and results stored
- [ ] Analysis 5 executed and results stored
- [ ] Results validated and exported
- [ ] Containers stopped cleanly

---

## 📖 Resources

- [Original dataset](http://stat-computing.org/dataexpo/2009/the-data.html)  
- [PIG Aggregate Functions](https://pig.apache.org/docs/latest/func.html#aggregate-functions)  
- [PIG Math Functions](https://pig.apache.org/docs/latest/func.html#math-functions)

---

**Author**: Big Data Lab — Apache PIG  
**Date**: November 2025  
**Version**: 1.1 (English translation and minor edits)