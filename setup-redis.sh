#!/bin/bash

# Define base setup path (current project directory)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$SCRIPT_DIR"
REDIS_VERSION=${REDIS_VERSION:-8.0.0}
REDIS_SRC_DIR="$BASE_DIR/redis-$REDIS_VERSION"
REDIS_TAR_FILE="$BASE_DIR/redis-$REDIS_VERSION.tar.gz"

install_redis() {
  echo "Redis is not installed. Installing Redis version $REDIS_VERSION locally under $BASE_DIR ..."
  mkdir -p "$BASE_DIR"
  cd "$BASE_DIR" || exit 1

  if [ ! -f "$REDIS_TAR_FILE" ]; then
    echo "Downloading Redis $REDIS_VERSION ..."
    curl -LO "https://download.redis.io/releases/redis-$REDIS_VERSION.tar.gz"
    mv "redis-$REDIS_VERSION.tar.gz" "$REDIS_TAR_FILE"
  fi

  if [ ! -d "$REDIS_SRC_DIR" ]; then
    echo "Extracting Redis $REDIS_VERSION ..."
    tar -xzf "$REDIS_TAR_FILE"
  fi

  echo "Building Redis $REDIS_VERSION ..."
  cd "$REDIS_SRC_DIR" || exit 1
  make
}
REDIS_CONFIG_TEMPLATE="$SCRIPT_DIR/redis.conf"

# Ports for instances (can be overridden by script arguments)
DEFAULT_PORTS=(6001 6002 6003 6004 6005 6006 6007 6008)
if [ "$#" -gt 0 ]; then
  PORTS=("$@")
else
  PORTS=("${DEFAULT_PORTS[@]}")
fi

# Make sure Redis is installed
if ! command -v redis-server &> /dev/null; then
  install_redis
  REDIS_SERVER_BIN="$REDIS_SRC_DIR/src/redis-server"
else
  REDIS_SERVER_BIN="$(command -v redis-server)"
fi

# Create base directory
mkdir -p $BASE_DIR

for PORT in "${PORTS[@]}"; do
  INSTANCE_DIR="$BASE_DIR/redis$PORT"
  CONFIG_FILE="$INSTANCE_DIR/redis$PORT.conf"
  DATA_DIR="$INSTANCE_DIR/data-$PORT"

  echo "Setting up Redis instance on port $PORT..."

  # Create instance directory
  mkdir -p "$INSTANCE_DIR"
  mkdir -p "$DATA_DIR"

  # Copy and modify config
  cp $REDIS_CONFIG_TEMPLATE "$CONFIG_FILE"

  # Modify the config file
  # sed -i "s/^port .*/port $PORT/" "$CONFIG_FILE"
  # sed -i "s|^pidfile .*|pidfile /tmp/redis_$PORT.pid|" "$CONFIG_FILE"
  # sed -i "s|^logfile .*|logfile /tmp/redis_$PORT.log|" "$CONFIG_FILE"
  # sed -i "s|^dir .*|dir $DATA_DIR|" "$CONFIG_FILE"
  # sed -i "s/^daemonize .*/daemonize yes/" "$CONFIG_FILE"

  sed -i '' 's/^port .*/port '$PORT'/' "$CONFIG_FILE"
  sed -i '' "s|^pidfile .*|pidfile /tmp/redis_$PORT.pid|" "$CONFIG_FILE"
  sed -i '' "s|^logfile .*|logfile /tmp/redis_$PORT.log|" "$CONFIG_FILE"
  sed -i '' "s|^dir .*|dir $DATA_DIR|" "$CONFIG_FILE"
  sed -i '' "s/^daemonize .*/daemonize yes/" "$CONFIG_FILE"


  # Start Redis instance
  "$REDIS_SERVER_BIN" "$CONFIG_FILE"

  echo "Redis $PORT started."
done

echo "✅ All Redis instances are up on all ports"
