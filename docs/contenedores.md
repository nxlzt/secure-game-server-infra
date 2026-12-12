# Contenedores

Los servicios corren con Podman sin privilegios, definidos como Quadlet (unidades de systemd). Los archivos están en [config/quadlets](../config/quadlets).

## Servicios

| Servicio | Programa | Memoria del programa | Límite del contenedor | CPU | Peso de CPU |
|---|---|---|---|---|---|
| proxy | Velocity con Geyser y Floodgate | 1024 MB | 1536 MB | 1 | Por defecto |
| lobby | Paper | 1 GB | 1536 MB | 1 | 256 |
| java | Paper | 3 GB | 3584 MB | 2 | 512 |
| survival | Paper | 5 GB | 6144 MB | 4 | 1024 |
| bedrock | Servidor Bedrock dedicado | No aplica | 2560 MB | 2 | 768 |

El límite del contenedor es mayor que la memoria del programa porque la JVM necesita espacio adicional. Se midió con `podman stats` que el pico de arranque supera la memoria del programa en 0,5 a 1 GB. `--memory-swap` igual a `--memory` desactiva el uso de swap.

## Endurecimiento

| Medida | Efecto |
|---|---|
| Podman sin privilegios | Un escape del contenedor no da acceso de root al host |
| `DropCapability=ALL` | El contenedor no conserva capacidades de Linux |
| `NoNewPrivileges=true` | El proceso no puede ganar privilegios |
| `PidsLimit` | Limita la cantidad de procesos |
| `Ulimit nofile` | Límite de archivos abiertos |
| Límites de memoria y CPU | Un servicio no puede dejar sin recursos a los demás |
| Cuenta de servicio sin contraseña ni shell | No se puede iniciar sesión con ella |
| Quadlets instalados por root | La cuenta de servicio no puede cambiar sus propias unidades |
| SELinux con `:U,Z` en los volúmenes | Confinamiento por contenedor y propietario correcto de los datos |
| Contención de tráfico saliente | Limita el daño si un servidor se compromete. Ver [contención saliente](contencion-saliente.md) |

## Publicación de puertos

- Solo el proxy y el servidor Bedrock publican puertos, y solo en la dirección del túnel.
- Los servidores Java (lobby, java, survival) no publican nada. Solo el proxy los alcanza por la red interna de contenedores.

## Autenticación

El proxy exige autenticación (`online-mode = true`) y reenvía la identidad de forma segura a los servidores. Los servidores tienen `ONLINE_MODE=FALSE` porque confían en el proxy. Esto solo es seguro si nadie más puede llegar a ellos, que es lo que garantiza no publicar sus puertos. Los servidores java y survival, además, aplican lista blanca.

Los jugadores de Bedrock que entran por Floodgate llevan un prefijo en el nombre. La lista blanca debe usar el nombre con ese prefijo.

## Particularidades

- Bedrock arranca directamente con el usuario destino. Ver el incidente en [incidentes](incidentes.md).
- Los volúmenes con `:U` cambian el propietario de forma recursiva en cada arranque. Esto afecta al respaldo (ver [respaldos](respaldos.md)).
- Los comandos de administración se dirigen al contenedor concreto: `podman exec <contenedor> rcon-cli ...`.
