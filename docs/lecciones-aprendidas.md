# Lecciones aprendidas

## Cambios y firewall

1. Auditar antes de bloquear, y comprobar que la auditoría funciona con una prueba deliberada. Un registro vacío puede significar sin tráfico o registro roto.
2. Todo cambio de firewall remoto necesita reversión automática.
3. Diagnosticar por capas: descartar la red antes de ampliar permisos. Un contenedor puede fallar por el endurecimiento y no por la red.
4. Un firewall activo no es un firewall persistente. Verificar el servicio y las reglas cargadas.
5. Comprobar el nodo en el que se está antes de aplicar un bloque de comandos.

## Respaldos y recuperación

6. Un respaldo exitoso y un respaldo restaurable son cosas distintas. Solo la restauración real prueba lo segundo.
7. Todo procedimiento automático necesita su equivalente manual documentado, con los mismos controles de seguridad.
8. Distinguir los estados esperados (apagado a propósito) de los fallos reales reduce el ruido de alertas.
9. Un respaldo en frío es válido, pero no reemplaza la retención ni la verificación de integridad.

## Monitoreo

10. Monitorear la ausencia de señal es tan importante como monitorear los errores.
11. Una alerta que llega por un fallo provocado confirma que el monitoreo funciona y, además, expone casos límite.
12. Medir y documentar el comportamiento real, no el configurado.

## Acceso y secretos

13. Un handshake válido de WireGuard junto con un rechazo de SSH apuntan a capas distintas.
14. `IdentitiesOnly yes` mejora la seguridad, pero convierte un nombre de archivo equivocado en un fallo total.
15. Restringir las llaves por origen limita el impacto de una filtración.
16. La identidad de administración debe poder reconstruirse sin depender del equipo que se pierde.
17. Añadir el acceso nuevo antes de retirar el antiguo.
18. Las URL de servicios de monitoreo se tratan como credenciales. Un secreto sin uso se elimina.

## Diseño

19. Un interruptor de emergencia no probado no existe. Hay que conocer también lo que no corta.
20. Reasignar el significado de las direcciones es menos riesgoso que cambiar identidades criptográficas cuando el único acceso a un nodo es el túnel.
21. Las dependencias de IP dinámica deben inventariarse y no recordarse.
22. Separar el canal de datos (túnel privado) del canal de notificación (HTTPS externo, sin datos sensibles) limita el impacto de cualquier fuga.
23. Cualquier salida en el arranque de la shell rompe `rsync`, `scp` y las automatizaciones sobre SSH. Los avisos deben ir condicionados a sesiones interactivas.
