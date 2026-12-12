# Respaldos cifrados e incrementales

## Resumen

Los servidores de juego se respaldan en caliente, sin detener los contenedores, hacia un nodo de almacenamiento independiente. Los respaldos son cifrados, incrementales y deduplicados (restic), viajan solo por el túnel privado y se automatizan con un temporizador de systemd. Cada ejecución avisa su resultado a un servicio de monitoreo externo.

| Aspecto | Resultado |
|---|---|
| Servidores incluidos | 5 (proxy, lobby, java, survival, bedrock) |
| Tiempo con los mundos congelados | Cerca de 8 segundos por ejecución |
| Duración de una ejecución incremental | Menos de 30 segundos |
| Tamaño lógico respaldado | Cerca de 1,2 GiB |
| Retención | 7 diarios, 4 semanales, 3 mensuales |
| Verificación | Muestra rotativa del 5 % de los datos en cada ejecución |
| Restauración probada | Sí, con arranque de un servidor desde la copia y sin red |

Archivos: [mc-backup.sh](../scripts/backup/mc-backup.sh), [mc-backup-run.sh](../scripts/backup/mc-backup-run.sh), [mc-backup.service](../scripts/systemd/mc-backup.service) y [mc-backup.timer](../scripts/systemd/mc-backup.timer).

## Arquitectura

```mermaid
flowchart LR
  subgraph srv["Nodo servidor"]
    T["Temporizador systemd"] --> W["mc-backup-run.sh"]
    W --> S["mc-backup.sh"]
    S -->|"RCON y save hold"| C["Contenedores"]
    S --> R["restic backup"]
  end
  R -->|"SFTP por WireGuard"| ST[("Nodo de almacenamiento: repositorio cifrado")]
  W -->|"inicio, éxito o fallo"| HC["Servicio de monitoreo de tareas"]
  HC --> N["Alertas por chat y correo"]
```

## Decisiones de diseño

| Decisión | Motivo |
|---|---|
| restic | Cifrado de extremo a extremo, deduplicación, instantáneas incrementales y verificación integrada |
| SFTP por el túnel privado | El almacenamiento no se expone a Internet ni a la red local |
| Llave SSH dedicada y restringida | Solo SFTP, solo desde la IP del servidor y sin passphrase para poder ejecutarse sin intervención |
| Usuario de almacenamiento aislado | Si el panel de monitoreo se compromete, no hay acceso de escritura a los respaldos |
| Quiescencia en lugar de apagado | No interrumpe a los jugadores |
| Lista explícita de directorios | Una carpeta nueva nunca se incluye por accidente |
| Retención agrupada por etiqueta | Un cambio de rutas no deja instantáneas fuera de la política |
| Temporizador con `Persistent=true` | Si el nodo estaba apagado, la tarea corre al arrancar |
| Monitoreo de tipo dead man's switch | Detecta también que el respaldo deje de ejecutarse |
| Cifrado del lado del cliente | El nodo de almacenamiento solo guarda datos que no puede leer |

## Flujo de una ejecución

1. Aviso de inicio al servicio de monitoreo.
2. Congelado de cada servidor Java con `save-off` y `save-all flush` por RCON.
3. Congelado de Bedrock con `save hold`, y `save query` en bucle hasta que confirma que los archivos están listos.
4. `restic backup` sobre la lista explícita de directorios.
5. Reanudación inmediata con `save-on` y `save resume`. Un `trap` lo garantiza aunque el respaldo falle.
6. Retención con `restic forget --prune`.
7. Verificación con `restic check --read-data-subset=5%`.
8. Aviso de resultado, con las últimas líneas del registro.

Con Podman sin privilegios, los datos pertenecen a un rango de UID subordinado. Por eso restic corre dentro de `podman unshare`.

## Verificación

| Nivel | Qué detecta | Frecuencia |
|---|---|---|
| `restic check` | Metadatos y snapshots inconsistentes | Cada respaldo |
| `check --read-data-subset=5%` | Corrupción en datos reales, por muestreo rotativo | Cada respaldo |
| Restauración real en entorno aislado | Que la copia realmente arranca | Manual, tras cambios relevantes |

Pruebas realizadas:

| Prueba | Resultado |
|---|---|
| Quiescencia en los 5 servidores | Confirmaciones esperadas de guardado y reanudación |
| Respaldo y retención | La política elimina las instantáneas antiguas |
| Corrupción deliberada de un paquete de datos | `check` normal no la detecta. `check --read-data` sí |
| Restauración completa | Cerca de 5.900 archivos y directorios (1,1 GiB) en unos 40 segundos |
| Arranque desde la copia, sin red | El servidor carga el mundo y la configuración restaurados |
| Fallo provocado | El monitoreo pasa a rojo en menos de 1 segundo y avisa por chat y correo |
| Recuperación | Una ejecución correcta devuelve el estado a verde |
| Claves y secretos de plugins | Incluidos en la instantánea, confirmado con `restic ls` |

## Monitoreo del respaldo

- Cada tarea tiene su propio check independiente, para que el aviso de una no tape el fallo de otra.
- La notificación no contiene datos del respaldo, solo el estado final y un resumen de la verificación.
- La URL del servicio es un secreto: archivo con modo 600, fuera del repositorio. Quien la conozca puede enviar avisos falsos.
- Se probó el ciclo completo: fallo simulado, alerta, recuperación y aviso de recuperación.

## Incidentes del respaldo

| Síntoma | Causa | Solución |
|---|---|---|
| restic no abre el repositorio dentro de `podman unshare` | Dentro del espacio de nombres el usuario aparece como UID 0 y ssh busca su configuración en el directorio de root | Pasar a ssh rutas absolutas: `-F`, `-i` y `UserKnownHostsFile` |
| Se respaldaron datos ajenos al proyecto | La ruta respaldada era el directorio padre | Lista explícita de directorios y `forget --prune` de las instantáneas afectadas |
| El tiempo con los mundos congelados pasó de 2 s a 12 s sin cambiar el script | La opción `:U` hace un `chown` recursivo en cada arranque, cambia el `ctime` y restic relee todos los archivos | `--ignore-ctime`. Se diagnosticó comparando `mtime` y `ctime` con `stat` |
| Una alerta de fallo habría quedado tapada | La URL de aviso apuntaba al check de otro servicio | Un check por tarea y una prueba de fallo real antes de darla por buena |
| Un `check` rutinario no revela corrupción interna | `restic check` sin `--read-data` solo valida estructura | Verificación periódica de una muestra con `--read-data-subset` |
| Archivos temporales distintos en cada ejecución | El perfilador del servidor crea archivos `.tmp` con nombre nuevo | Exclusión de ese directorio |
| El respaldo programado falló | Los contenedores estaban detenidos y no había a quién enviar los comandos de quiescencia | Procedimiento manual y mejora de diseño (ver abajo) |

## Contingencia: contenedores detenidos

El script aborta si los contenedores no están en ejecución. Un servidor apagado a propósito no debería contar como un respaldo fallido. El procedimiento manual está en [respaldo-manual](../runbooks/respaldo-manual.md).

Mejora propuesta, aún no implementada: que el script distinga los estados.

| Estado del contenedor | Quiescencia | Respaldo | Señal al monitor |
|---|---|---|---|
| Activo | Sí | Sí | Éxito |
| Detenido | No | Sí | Éxito con advertencia |
| Fallo real (red, repositorio, disco) | No aplica | No | Fallo |

## Limitaciones

- Los respaldos están en el mismo sitio físico que los servidores. Protegen contra corrupción, borrado accidental y fallo de disco, pero no contra robo, incendio o un fallo eléctrico que afecte a ambos nodos. Mejora prevista: copia externa cifrada.
- Sin la contraseña del repositorio los respaldos son irrecuperables. Se guarda también fuera del nodo, en un gestor de contraseñas.
- La llave de respaldo no tiene passphrase para permitir la ejecución sin intervención. Se mitiga con las restricciones de la llave y el aislamiento del usuario de almacenamiento.
- La restauración completa se verificó a mano y conviene repetirla de forma periódica.
- La verificación por muestreo es probabilística: cubre el repositorio completo a lo largo de varias ejecuciones.

## Procedimientos

- [Respaldo manual](../runbooks/respaldo-manual.md)
- [Restaurar un respaldo](../runbooks/restaurar-respaldo.md)
