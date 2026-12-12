# Monitoreo

| Archivo | Contenido |
|---|---|
| prometheus.yml | Objetivos de métricas y conexión con Alertmanager |
| rules.yml | Reglas de ejemplo, incluida Watchdog |
| alertmanager.yml | Rutas y receptores. Watchdog va al servicio externo de latido |
| alertmanager.container | Unidad Quadlet de Alertmanager, con secretos montados como archivo |

Crear los secretos sin dejar el valor en el historial ni en la lista de procesos:

```bash
read -rs HC_URL
printf '%s' "$HC_URL" | podman secret create healthchecks_ping_url -
unset HC_URL
```

Validar la configuración antes de aplicarla:

```bash
podman run --rm \
  -v <RUTA_CONFIG>:/etc/alertmanager:ro \
  --secret alertmanager_chat_webhook --secret healthchecks_ping_url \
  --entrypoint amtool quay.io/prometheus/alertmanager:v0.34.2 \
  check-config /etc/alertmanager/alertmanager.yml
```
