# Contención del tráfico saliente

## Objetivo

Limitar el daño si un servidor de juego se compromete: shell inversa, minería de criptomonedas o movimiento lateral hacia la red local.

## Diseño

Un conjunto de reglas nftables en el hook `output` filtra solo el tráfico generado por la cuenta de servicio que ejecuta los contenedores (`meta skuid`). El resto del sistema no se ve afectado. Reglas completas: [mcegress.nft](../config/nftables/mcegress.nft).

| Destino permitido | Motivo |
|---|---|
| Loopback y conexiones ya establecidas | Respuestas a jugadores y tráfico interno |
| Resolver DNS local (53/tcp y 53/udp) | Resolución de nombres |
| Nodo de almacenamiento por el túnel (22/tcp) | Respaldos por SFTP |
| 443/tcp hacia direcciones públicas | Autenticación (Mojang, Microsoft, Xbox), descarga de versiones y plugins, imágenes de contenedores y avisos de monitoreo |

Todo lo demás se descarta y se registra. Las redes privadas (RFC 1918, CGNAT y direcciones de enlace local) quedan excluidas del permiso 443, lo que impide el movimiento lateral hacia la red local.

La regla `ct state established,related accept` es imprescindible: sin ella se descartan las respuestas a los jugadores ya conectados.

## Metodología: auditar antes de bloquear

1. Modo auditoría. La última regla registraba y aceptaba. El registro muestra qué dejaría de funcionar al bloquear.
2. Cobertura. La observación duró unos 3 días, así que se provocaron los flujos poco frecuentes: reinicio de todos los contenedores, `podman pull`, respaldo manual y conexión de jugadores.
3. Resumen de destinos por protocolo, IP y puerto, con [resumen-destinos-salida.sh](../scripts/security/resumen-destinos-salida.sh). El resultado fue vacío: los permisos ya cubrían todo el tráfico legítimo.
4. Verificación del mecanismo antes de confiar en el resultado vacío. Una conexión de prueba a un puerto no permitido incrementó el contador de la regla final y generó una línea en el registro.

## Paso a bloqueo con red de seguridad

```bash
sudo cp /etc/nftables-mcegress.nft /etc/nftables-mcegress.audit.bak
sudo sed -i 's|counter log prefix "mc-egress: " accept|counter log prefix "mc-egress-drop: " drop|' \
     /etc/nftables-mcegress.nft
sudo nft -c -f /etc/nftables-mcegress.nft          # valida la sintaxis
# Reversión automática a los 10 minutos si algo sale mal
sudo systemd-run --unit=mcegress-rollback --on-active=10min \
     /usr/sbin/nft -f /etc/nftables-mcegress.audit.bak
sudo nft -f /etc/nftables-mcegress.nft
# ...pruebas...
sudo systemctl stop mcegress-rollback.timer          # solo si todo funcionó
```

Un temporizador transitorio de systemd restaura la configuración anterior sin intervención. Si el cambio rompe algo y se pierde el acceso, el sistema se recupera solo.

## Validación

| Prueba | Resultado |
|---|---|
| Conexión a un puerto no permitido | Bloqueada y registrada |
| Reinicio de los 5 contenedores | Sin bloqueos legítimos |
| DNS, HTTPS y SFTP al nodo de almacenamiento | Correctos |
| Aviso de monitoreo (latido) | Correcto |
| Respaldo programado completo bajo bloqueo | Correcto |
| Registro de bloqueos tras 24 horas con jugadores | Solo las pruebas deliberadas |

## Limitaciones

- Permitir 443 hacia cualquier dirección pública no impide la exfiltración por HTTPS. Sí impide shells inversas en otros puertos, minería en puertos no estándar y el escaneo de la red local.
- Mejora prevista: conjuntos de nftables llenados por un temporizador que resuelva una lista de dominios permitidos (Mojang, Microsoft, PaperMC, GeyserMC y registros de imágenes), para cerrar también el 443.

## Incidente asociado

Tras el cambio, Bedrock quedó en un bucle de reinicios. El firewall no era la causa. Ver [incidentes](incidentes.md).
