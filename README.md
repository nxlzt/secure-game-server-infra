# Infraestructura segura para servidores de juego

Registro técnico de una plataforma que aloja servidores de Minecraft (Java y Bedrock) en contenedores sin privilegios, con una red privada entre nodos y una sola entrada pública.

El repositorio reúne la arquitectura, las configuraciones, los procedimientos de operación y los incidentes que se resolvieron durante el proyecto. Todos los nombres, direcciones, llaves y credenciales son genéricos.

## Qué muestra este proyecto

- Contenedores sin privilegios (rootless) con Podman y Quadlet, bajo SELinux, con límites de memoria, CPU y procesos.
- Red privada WireGuard entre cuatro nodos, sin puertos expuestos en la red doméstica.
- Defensa del borde: HAProxy con PROXY protocol, límites por IP en nftables y detección con CrowdSec.
- Contención del tráfico saliente de los contenedores, con auditoría previa y reversión automática.
- Respaldos cifrados e incrementales con restic, con restauración probada.
- Monitoreo con Prometheus, Alertmanager y Grafana, más un latido externo que avisa si el propio monitoreo cae.
- Acceso SSH restringido al túnel y plan de recuperación del nodo de control.
- Procedimientos de operación (runbooks) y un registro de incidentes con causa y solución.
- Automatización inicial con Ansible y scripts de revisión.

## Arquitectura

```mermaid
flowchart LR
    JJ["Jugadores Java"] --> B
    JB["Jugadores Bedrock"] --> B
    subgraph B["Nodo de borde (nube)"]
        H["HAProxy"]
        D["DNAT y límites por IP"]
        C["CrowdSec"]
    end
    B -- "WireGuard" --> S
    subgraph S["Nodo servidor"]
        P["Proxy: Velocity, Geyser, Floodgate"]
        L["lobby"]
        J["java"]
        SV["survival"]
        BD["bedrock"]
        P --> L
        P --> J
        P --> SV
    end
    S -- "SFTP por WireGuard" --> A["Nodo de almacenamiento y monitoreo"]
    K["Nodo de control"] -- "SSH por WireGuard" --> B
    K -- "SSH por WireGuard" --> S
    K -- "SSH por WireGuard" --> A
```

Más detalle en [docs/arquitectura.md](docs/arquitectura.md).

## Resultados medidos

| Aspecto | Resultado |
|---|---|
| Servidores respaldados | 5 (proxy, lobby, java, survival, bedrock) |
| Tiempo con los mundos congelados durante un respaldo | Cerca de 8 segundos |
| Duración de un respaldo incremental completo | Menos de 30 segundos |
| Restauración completa (1,1 GiB, unos 5.900 archivos) | Cerca de 40 segundos |
| Retención de respaldos | 7 diarios, 4 semanales, 3 mensuales |
| Verificación de integridad | Muestra rotativa del 5 % de los datos en cada ejecución |
| Detección de caída del monitoreo | 8 minutos como máximo; medido en una prueba real |
| Contención de tráfico saliente | 24 horas con jugadores conectados sin bloqueos no previstos |

## Estructura del repositorio

```
docs/         Arquitectura, decisiones de diseño, incidentes y lecciones aprendidas
runbooks/     Procedimientos paso a paso para operar y recuperar la plataforma
config/       Configuraciones de ejemplo (WireGuard, firewall, nftables, HAProxy, contenedores, monitoreo)
scripts/      Respaldos, unidades de systemd y revisiones de seguridad
automation/   Playbook de Ansible para preparar el nodo servidor
```

## Documentación

Arquitectura y diseño

- [Arquitectura](docs/arquitectura.md)
- [Red WireGuard](docs/red-wireguard.md)
- [Firewall por nodo](docs/firewall.md)
- [Contenedores](docs/contenedores.md)

Seguridad

- [Defensa del borde](docs/defensa-del-borde.md)
- [Contención del tráfico saliente](docs/contencion-saliente.md)
- [Apertura pública por etapas](docs/apertura-por-etapas.md)
- [Acceso SSH](docs/acceso-ssh.md)

Operación

- [Respaldos](docs/respaldos.md)
- [Monitoreo y latido externo](docs/monitoreo.md)
- [Corte al nodo servidor y PROXY protocol](docs/corte-al-nodo-servidor.md)
- [Migración del nodo servidor](docs/migracion-del-nodo-servidor.md)
- [Migración del nodo de control](docs/migracion-del-nodo-de-control.md)

Resumen

- [Incidentes y soluciones](docs/incidentes.md)
- [Lecciones aprendidas](docs/lecciones-aprendidas.md)
- [Procedimientos (runbooks)](runbooks/README.md)
- [Automatización](automation/README.md)

## Trabajo pendiente

- Copia externa y cifrada de los respaldos (hoy el almacenamiento está en el mismo sitio que el servidor).
- Pruebas de restauración periódicas y no solo manuales.
- Limitar el tráfico saliente por nombre de dominio, para cerrar también el puerto 443.
- Actualizar las reglas que dependen de la IP pública de forma automática (DNS dinámico).
- Regla de inhibición en Alertmanager para evitar falsas alarmas cuando el monitoreo pierde conectividad.
- Que el script de respaldo distinga entre servidor apagado y servidor con error.
- Documentar y probar el corte de sesiones Bedrock y Geyser que llegan por DNAT.

## Sobre los datos del repositorio

Las direcciones del túnel (10.200.0.0/24) son un ejemplo. Las direcciones públicas, las de la red local, los usuarios, los nombres de equipo, las llaves y las URL de servicios aparecen como marcadores entre `<` y `>`. Las configuraciones son plantillas de referencia, no un despliegue listo para copiar.

## Licencia

MIT. Ver [LICENSE](LICENSE).
