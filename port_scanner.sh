#!/bin/bash

TARGET=""
SCAN_TCP=false
SCAN_UDP=false

PORTS="1-1024"
PARALLEL_JOBS=50
TIMEOUT=1

usage() {
  echo "Uso: $0 -t|-u [-p <puertos>] [-j <jobs>] [-w <timeout>] <DIRECCIÓN_IP>"
  echo
  echo "Opciones:"
  echo "  -t                  Realizar un escaneo TCP."
  echo "  -u                  Realizar un escaneo UDP."
  echo "  -p <puertos>        Puertos a escanear. ( defecto: \"$PORTS\")"
  echo "                      Formatos: '80', '1-1024', '80,443,1000-2000'."
  echo "  -j <jobs>           Número de escaneos en paralelo. (defecto: $PARALLEL_JOBS)"
  echo "  -w <timeout>        Timeout en segundos para cada puerto. (defecto: $TIMEOUT)"
  echo "  -h                  Mostrar este mensaje de ayuda."
  echo
  echo "Ejemplo: $0 -t -p 1-1024 192.168.1.1"
  echo "Ejemplo: $0 -t -u -p 80,443,53 192.168.1.1"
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
  echo "[-] Error: Se requiere una dirección IP."
  usage
fi

if [ "$SCAN_TCP" = false ] && [ "$SCAN_UDP" = false ]; then
  echo "[-] Error: Debes seleccionar al menos un tipo de escaneo (-t para TCP, -u para UDP)."
  usage
fi

if ! command -v nc &> /dev/null; then
    echo "[-] Error: 'nc' (netcat) no está instalado. Por favor, instálalo para continuar."
    exit 1
fi

scan_ports() {
  local protocol=$1
  local proto_flag=""

  [ "$protocol" == "udp" ] && proto_flag="-u"

  echo
  echo "[*] Escaneando puertos $protocol en $TARGET (Puertos: $PORTS)..."

  local port_sequence=$(echo "$PORTS" | sed -e 's/,/ /g' -e 's/-/ /g' | xargs seq)

  for port in $port_sequence; do
    (nc -z $proto_flag -w $TIMEOUT $TARGET $port &> /dev/null && echo "[+] Puerto $port/$protocol abierto") &

    if (( $(jobs -r -p | wc -l) >= PARALLEL_JOBS )); then
      wait -n
    fi
  done

  wait
  echo "[*] Escaneo $protocol completado."
}

if [ "$SCAN_TCP" = true ]; then
  scan_ports "tcp"
fi

if [ "$SCAN_UDP" = true ]; then
  scan_ports "udp"
  echo "[!] AVISO: El escaneo UDP con netcat no es fiable. Un puerto abierto"
  echo "    puede aparecer como cerrado si no hay respuesta, lo cual es común."
fi

echo
echo "[*] Todas las tareas han finalizado."
echo "[i] Para resultados más precisos y avanzados, considera usar nmap."
