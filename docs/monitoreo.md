# Monitoreo y latido externo

## Componentes

Todo corre sin privilegios en el nodo de almacenamiento y monitoreo, bajo un usuario dedicado.

| Componente | Función |
|---|---|
| Exportadores de métricas de sistema | En cada nodo, expuestos solo por el túnel y accesibles solo desde el nodo de monitoreo |
| Exportador de métricas de contenedores | En el nodo servidor |
| Prometheus | Recolecta métricas y evalúa reglas de alerta |
| Alertmanager | Enruta las alertas a un canal de chat mediante un webhook guardado como secreto |
| Grafana | Paneles definidos como código |
| Latido externo | Servicio de terceros que alerta si deja de recibir una señal periódica |

Configuración en [config/monitoring](../config/monitoring). Las reglas incluidas son de ejemplo.

Las alertas cubren disponibilidad de servicios, consumo de recursos y estado de contenedores. Se validaron con caídas deliberadas, confirmando la llegada de avisos por los tres canales: reglas internas, enrutador y latido externo.

## El problema del punto ciego

Un monitoreo alojado en el mismo sitio que lo vigilado no avisa si cae el propio sitio.

| Fallo | Se alerta |
|---|---|
| Cae un nodo vigilado | Sí, por Alertmanager |
| Cae el nodo de monitoreo | No |
| Se corta internet o la electricidad del sitio | No |
| Alertmanager o Prometheus dejan de funcionar | No |

## Solución: dead man's switch

```mermaid
flowchart LR
    P["Prometheus: regla Watchdog, siempre activa"] --> A["Alertmanager: ruta dedicada"]
    A -- "POST HTTPS periódico" --> H["Servicio externo de latido"]
    H -- "pings ausentes" --> C1["Correo"]
    H -- "pings ausentes" --> C2["Chat"]
```

Watchdog es una alerta que siempre está activa. Mientras el pipeline funciona, Alertmanager la envía de forma continua al servicio externo. Si los avisos dejan de llegar, el servicio declara la caída. La señal es la ausencia de mensajes, por lo que no depende de que el nodo caído pueda comunicar algo.

| Decisión | Motivo |
|---|---|
| Servicio externo con plan gratuito | Vive fuera del sitio y cubre el corte total. Contrapartida: un tercero que solo recibe latidos |
| Periodo de 5 minutos y gracia de 3 | Tolera la pérdida de un aviso sin alertar. Detección máxima: 8 minutos |
| Ruta dedicada con `repeat_interval` corto | Alertmanager reenvía una alerta activa solo cada `repeat_interval` (4 horas por defecto) |
| `send_resolved: false` | Un aviso de resuelto se leería como señal de vida justo cuando algo falla |
| URL de aviso como secreto de Podman | Quien la conozca puede enviar avisos falsos y ocultar una caída |
| Dos canales independientes, correo y chat | Si uno falla, queda el otro |
| Cuenta del servicio con contraseña única y verificación en dos pasos | La cuenta decide si se recibe el aviso de una caída |

La URL se guarda como secreto de Podman y se monta como archivo de solo lectura en el contenedor. Alertmanager la lee con `url_file`, por lo que nunca aparece en la configuración ni en el repositorio. Los comandos están en el [README de monitoreo](../config/monitoring/README.md).

## Prueba de caída

Se desconectó el cable de red del nodo de monitoreo para simular un corte total, y se reconectó pasados unos minutos.

| Momento | Evento |
|---|---|
| T0 | Último aviso recibido |
| T0 + 5 min | El check pasa a Late (dentro de la gracia, sin aviso) |
| T0 + 8 min | El check pasa a Down y llegan los avisos por correo y chat |
| T0 + 10 min | Reconexión: el siguiente aviso devuelve el check a Up y llega el aviso de recuperación |

La detección ocurrió a los 8 minutos, igual que el máximo teórico.

## Hallazgos

1. La cadencia real fue de unos 2 minutos y no de 1. Con `repeat_interval` y `group_interval` iguales a 1 minuto, Alertmanager solo reenvía cuando el tiempo transcurrido supera el intervalo. No afecta a la detección, pero la documentación debe reflejar el valor medido.
2. El contador de downtime del servicio no mide el corte real. Reportó 1 min 20 s (tiempo en estado Down) y la interrupción fue de unos 10 minutos.
3. Un monitor aislado genera falsos positivos. Al recuperar conectividad llegaron alertas de objetivo caído que se resolvieron solas. Mejora pendiente: una regla de inhibición cuando todos los objetivos fallan a la vez.
4. Se eliminó un secreto sin uso, de un canal SMTP descartado. Un secreto sin consumidor es superficie de ataque sin beneficio.
5. La IP pública del sitio cambió tras la reconexión. Ver [cambio de IP pública](../runbooks/cambio-de-ip-publica.md).

## Limitaciones

- Depende de un tercero. Alternativa: un vigilante propio en el nodo de borde que consulte la salud de Alertmanager por el túnel, a costa de gestionar un secreto adicional en un nodo expuesto.
- El latido indica que el pipeline cayó, no qué componente.
- La detección es en minutos, no en segundos.
