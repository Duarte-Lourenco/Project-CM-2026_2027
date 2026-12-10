#!/bin/bash
# Servidor iperf3 ligado ao router (FiberGateway) por CABO.
# Uso: ./server.sh <interface_ethernet> [porta]
# Exemplo: ./server.sh enp2s0

IF=${1:?Indica a interface Ethernet, ex.: ./server.sh enp2s0}
PORT=${2:-5201}
LOG="server_$(date +%Y%m%d_%H%M%S).json"

command -v iperf3 >/dev/null || { echo "Falta o iperf3: sudo apt install iperf3"; exit 1; }

# 1) Ligação por cabo ativa?
if [ "$(cat /sys/class/net/$IF/operstate 2>/dev/null)" != "up" ]; then
  echo "A interface $IF não está ligada. Confirma o cabo ao router."; exit 1
fi
SPEED=$(cat /sys/class/net/$IF/speed 2>/dev/null)
echo "Ethernet $IF: ${SPEED:-?} Mb/s"
[ -n "$SPEED" ] && [ "$SPEED" -lt 1000 ] && echo "AVISO: link < 1 Gb/s, pode limitar os testes!"

# 2) IP que os clientes vão usar
IP=$(ip -4 -o addr show "$IF" | awk '{print $4}' | cut -d/ -f1)
[ -z "$IP" ] && { echo "Sem IP em $IF (DHCP do router?)"; exit 1; }

# 3) Avisa se o Wi-Fi do servidor estiver ligado (o tráfego tem de ir pelo cabo)
if nmcli radio wifi 2>/dev/null | grep -q enabled; then
  echo "AVISO: o Wi-Fi do servidor está ligado. Desliga-o: nmcli radio wifi off"
fi

# 4) Firewall
if command -v ufw >/dev/null && sudo -n ufw status 2>/dev/null | grep -q "Status: active"; then
  echo "AVISO: o ufw está ativo. Abre a porta: sudo ufw allow $PORT"
fi

echo
echo "==============================================="
echo "  Servidor: $IP  porta $PORT"
echo "  Nos clientes: iperf3 -c $IP -p $PORT"
echo "  Log JSON: $LOG"
echo "==============================================="
echo "(Ctrl+C para parar)"
iperf3 -s -p "$PORT" -J --logfile "$LOG"
