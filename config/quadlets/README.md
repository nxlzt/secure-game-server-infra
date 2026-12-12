# Quadlets

Unidades de Podman para el usuario de servicio sin privilegios. Ruta de instalación en el nodo servidor:

```
/etc/containers/systemd/users/<UID>/
```

Se instalan como root para que la cuenta de servicio no pueda modificar sus propias unidades. Los volúmenes usan `:U,Z` (cambio de propietario al espacio de nombres del contenedor y etiqueta SELinux).

| Archivo | Servicio |
|---|---|
| mc.network | Red interna de los contenedores |
| proxy.container | Velocity con Geyser y Floodgate |
| lobby.container | Servidor lobby (Paper) |
| java.container | Servidor Java (Paper) |
| survival.container | Servidor survival (Paper) |
| bedrock.container | Servidor Bedrock dedicado |
