#!/bin/bash

TARGET=""
SCAN_TCP=false
SCAN_UDP=false

PORTS="1-1024"
PARALLEL_JOBS=50
TIMEOUT=1

usage() {
  echo "Uso: $0 -t|-u [-p <ports>] [-j <jobs>] [-w <timeout>] <IP>"
  echo
  echo "Opciones:"
  echo "  -t                  TCP Scan."
  echo "  -u                  UDP Scan."
  echo "  -p <puertos>        Ports to scan. ( deafult: \"$PORTS\")"
  echo "                      Formats permitted: '80', '1-1024', '80,443,1000-2000'."
  echo "  -j <jobs>           Number of threads. (default: $PARALLEL_JOBS)"
  echo "  -w <timeout>        Timeout for each port. (default: $TIMEOUT)"
  echo "  -h                  Show help message."
  echo
  echo "Example: $0 -t -p 1-1024 192.168.1.1"
  echo "Example: $0 -t -u -p 80,443,53 192.168.1.1"
  exit 1
}

while getopts "tup:j:w:h" opt; do
  case ${opt} in
    t) SCAN_TCP=true ;;
    u) SCAN_UDP=true ;;
    p) PORTS=$OPTARG ;;
    j) PARALLEL_JOBS=$OPTARG ;;
    w) TIMEOUT=$OPTARG ;;
    h) usage ;;
    \?) usage ;;
  esac
done

shift $((OPTIND -1))
TARGET=$1


if [ -z "$TARGET" ]; then
  echo "[-] Error: IP Address required."
  usage
fi

if [ "$SCAN_TCP" = false ] && [ "$SCAN_UDP" = false ]; then
  echo "[-] Error: Must select the type of the scan (-t for TCP, -u for UDP)."
  usage
fi

if ! command -v nc &> /dev/null; then
    echo "[-] Error: 'nc' (netcat) not intalled."
    exit 1
fi

scan_ports() {
  local protocol=$1
  local proto_flag=""

  [ "$protocol" == "udp" ] && proto_flag="-u"

  echo
  echo "[*] Scanning ports $protocol in $TARGET (Puertos: $PORTS)..."

  local port_sequence=$(echo "$PORTS" | sed -e 's/,/ /g' -e 's/-/ /g' | xargs seq)

  for port in $port_sequence; do
    (nc -z $proto_flag -w $TIMEOUT $TARGET $port &> /dev/null && echo "[+] Port $port/$protocol open") &

    if (( $(jobs -r -p | wc -l) >= PARALLEL_JOBS )); then
      wait -n
    fi
  done

  wait
  echo "[*] Scan $protocol completed."
}

if [ "$SCAN_TCP" = true ]; then
  scan_ports "tcp"
fi

if [ "$SCAN_UDP" = true ]; then
  scan_ports "udp"
  echo "[!] WARNING: UDP scan with netcat is unreliable. An open port"
  echo "    it may appear as closed if there is no response, which is common."
fi

echo
echo "[*] All jobs finished."
echo "[i] For more accurate and advanced results, consider using nmap."
