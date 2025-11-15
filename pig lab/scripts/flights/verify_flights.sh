// ...existing code...
#!/bin/bash
#
# Setup Script - Flights Analysis (English)
#

echo "✈️ Setting up environment for flights analysis..."
echo ""

# 1. Check HDFS
echo "1️⃣ Checking HDFS..."
if ! hdfs dfsadmin -report &> /dev/null; then
    echo "❌ HDFS is not running. Starting HDFS..."
    start-dfs.sh || { echo "Failed to start HDFS"; exit 1; }
    sleep 5
fi
# start YARN if not running
if ! yarn node -list &> /dev/null; then
    echo "ℹ️ Starting YARN..."
    start-yarn.sh || echo "Warning: start-yarn.sh failed or YARN already running"
fi
echo "✅ HDFS & YARN check complete"
echo ""

# 2. Create HDFS directories
echo "2️⃣ Creating HDFS directories..."
hdfs dfs -mkdir -p /user/${USER:-root}
hdfs dfs -mkdir -p input/flights
hdfs dfs -mkdir -p pigout/flights
echo "✅ Directories ensured in HDFS"
echo ""

# 3. Upload CSV files to HDFS
echo "3️⃣ Uploading CSV files to HDFS..."
CANDIDATES=(
  "/tmp/sample_flights.csv"
  "/shared_volume/pig/data/flights/sample_flights.csv"
  "/shared_volume/data/flights/sample_flights.csv"
)

UPLOADED=0
for f in "${CANDIDATES[@]}"; do
  if [ -f "$f" ]; then
    echo "Uploading from: $f"
    hdfs dfs -put -f "$f" input/flights/ && UPLOADED=1 && break
  fi
done

if [ $UPLOADED -eq 0 ]; then
  echo "❌ sample_flights.csv not found in any expected location."
  echo "   Please copy sample_flights.csv to one of:"
  echo "     - /tmp/"
  echo "     - /shared_volume/pig/data/flights/"
  echo "     - /shared_volume/data/flights/"
  exit 1
fi
echo "✅ CSV uploaded to HDFS"
echo ""

# 4. Verify data in HDFS
echo "4️⃣ Verifying data in HDFS..."
echo ""
echo "Files in HDFS (input/flights/):"
hdfs dfs -ls input/flights/ || echo "No files listed"
echo ""

echo "Number of lines in sample:"
hdfs dfs -cat input/flights/sample_flights.csv | wc -l || true
echo ""

echo "Preview (first 5 lines):"
hdfs dfs -cat input/flights/sample_flights.csv | head -5 || true
echo ""

echo "Header preview:"
hdfs dfs -cat input/flights/sample_flights.csv | head -1 || true
echo ""

# 5. Done
echo "✅ Setup complete."
echo ""
echo "You can now run the PIG scripts (example):"
echo "  pig -x mapreduce /tmp/scripts/flights/f01_top_airports.pig"
echo "  pig -x mapreduce /tmp/scripts/flights/f05_popular_routes.pig"
echo ""
echo "Dataset source:"
echo "  http://stat-computing.org/dataexpo/2009/the-data.html"
echo ""
```// filepath: c:\Users\DELL\Desktop\Big Data\BigDataLabs\pig lab\scripts\flights\verify_flights.sh