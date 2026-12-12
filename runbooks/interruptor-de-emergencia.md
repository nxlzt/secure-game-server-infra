# Interruptor de emergencia

## Cuándo usarlo

Ataque en curso, abuso masivo o sospecha de compromiso de un servidor.

## Qué hay que saber antes

Las listas de seguridad de la nube son con estado. Retirar la regla de entrada impide conexiones nuevas, pero no corta las sesiones ya establecidas. Por eso el corte tiene dos niveles.

## Pasos

1. En la consola de la nube, retirar la regla de entrada del servicio afectado. Esto impide conexiones nuevas.
2. En el nodo de borde, detener el balanceador para cortar las sesiones Java y Geyser TCP ya establecidas:

   ```bash
   sudo systemctl stop haproxy
   ```

3. Comprobar que no entran conexiones nuevas:

   ```bash
   sudo journalctl -u haproxy --since "-2min" -o cat | tail
   ```

## Recuperación

1. Resolver la causa.
2. Iniciar el balanceador: `sudo systemctl start haproxy`.
3. Restablecer la regla de entrada en la nube.
4. Probar desde una red externa.

## Pendiente

Las sesiones Bedrock y Geyser UDP que llegan por DNAT no dependen de HAProxy. Falta documentar y probar su corte, por ejemplo retirando las reglas de reenvío y limpiando la tabla de conexiones. Hasta probarlo, no se considera cubierto.

## Prueba

El interruptor se prueba antes de anunciar cualquier etapa de apertura, en sus dos niveles.
