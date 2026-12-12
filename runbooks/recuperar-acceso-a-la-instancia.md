# Recuperar el acceso a la instancia en la nube

Cuando se pierde el acceso SSH a la instancia y no hay consola ni llave disponible. Probar en este orden.

1. Run Command del agente de la nube, si el plugin está habilitado. Permite añadir la llave pública sin SSH.
2. Conexión de consola. Puede requerir arrancar en modo de recuperación, porque la cuenta de servicio no tiene contraseña.
3. Volumen de arranque. Detener la instancia, montar el volumen en otra, editar `authorized_keys` y devolverlo.

## Antes de reconstruir la instancia

Reservar una IP pública fija. La IP actual es el endpoint de WireGuard de los demás peers. Si cambia, hay que actualizar todos los nodos.

## Prevención

- Mantener una vía de acceso por consola a cada nodo mientras se hacen migraciones.
- Tener preparado el peer de emergencia descrito en [acceso SSH](../docs/acceso-ssh.md).
