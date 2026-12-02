#!/bin/bash
# Calibração do router: regista RSSI e débito físico a várias distâncias.
# Uso: ./calib.sh <interface> [ip_router]
# Exemplo: ./calib.sh wlp3s0 192.168.1.254

IF=${1:?Indica a interface Wi-Fi, ex.: ./calib.sh wlp3s0}
ROUTER=${2:-192.168.1.254}
SAMPLES=20          # amostras por ponto (1 por segundo)
OUT="calib_$(date +%Y%m%d_%H%M%S).csv"

echo "timestamp,dist_m,signal_dbm,tx_bitrate_mbps,rx_bitrate_mbps,bssid,freq_mhz" > "$OUT"

# Tráfego leve em fundo para a placa adaptar o débito (senão o bitrate fica parado)
ping -i 0.2 "$ROUTER" > /dev/null 2>&1 &
PING_PID=$!
trap 'kill $PING_PID 2>/dev/null' EXIT

echo "A gravar em $OUT"
while true; do
  read -rp "Distância em metros (ou q para sair): " D
  [ "$D" = "q" ] && break
  echo "A medir em $D m... (não te mexas ${SAMPLES}s)"
  for i in $(seq 1 $SAMPLES); do
    L=$(iw dev "$IF" link)
    if echo "$L" | grep -q "Not connected"; then
      echo "$(date +%s.%N),$D,,,,," >> "$OUT"
    else
      S=$(echo "$L"  | awk '/signal:/{print $2}')
      TX=$(echo "$L" | awk '/tx bitrate:/{print $3}')
      RX=$(echo "$L" | awk '/rx bitrate:/{print $3}')
      B=$(echo "$L"  | awk '/Connected to/{print $3}')
      F=$(echo "$L"  | awk '/freq:/{print $2}')
      echo "$(date +%s.%N),$D,$S,$TX,$RX,$B,$F" >> "$OUT"
    fi
    sleep 1
  done
  tail -n $SAMPLES "$OUT" | awk -F, '{s+=$3; n++} END {if(n) printf "Feito: média %.1f dBm\n", s/n}'
done
echo "Terminado. Dados em $OUT"
