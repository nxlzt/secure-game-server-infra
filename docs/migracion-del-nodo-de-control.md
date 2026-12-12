# Migración del nodo de control y recuperación de acceso SSH

## Resumen

El nodo de control es el equipo desde el que se administra toda la infraestructura. Este documento describe cómo se migró a otra distribución en el mismo hardware, qué falló en el acceso SSH, cómo se diagnosticó y qué diseño se adopta para reconstruir el control en una emergencia. El concepto de identidad de control está en [acceso SSH](acceso-ssh.md).

## Procedimiento de migración

1. Cifrar el medio de transporte. La memoria USB se prepara con LUKS antes de copiar nada. Una llave privada nunca viaja en un medio sin cifrar.
2. Copiar preservando permisos: configuración de WireGuard, directorio `~/.ssh` y repositorios de trabajo, con `cp -a`.
3. Verificar antes de formatear. Comparar sumas SHA-256 de las llaves, validar la configuración de WireGuard con `wg-quick strip` y reabrir el contenedor cifrado una vez para confirmar la passphrase.
4. Restaurar en el sistema nuevo con propietarios y modos correctos: `0700` en `~/.ssh`, `0600` en llaves y configuración, y `0600` de root en `wg0.conf`.
5. Mantener la dirección de red local del nodo, porque los demás nodos solo aceptan WireGuard desde direcciones concretas.
6. Usar un único gestor de firewall.
7. Borrado seguro de la memoria USB al terminar: destruir el encabezado LUKS con `cryptsetup erase`, `wipefs` y sobrescritura con datos aleatorios. Borrar o formatear no es suficiente.

## Incidente: el túnel funcionaba, pero SSH rechazaba la llave

Síntoma. Tras la migración, `wg show` mostraba handshakes recientes con los tres peers, pero SSH respondía `Permission denied (publickey)` en todos los nodos.

Diagnóstico.

- Un handshake reciente descarta el túnel. El rechazo viene de la capa SSH.
- `ssh -v` mostró que se ofrecía una llave, pero no la autorizada.
- La configuración copiada tenía `Host *` con `IdentitiesOnly yes` e `IdentityFile ~/.ssh/<NOMBRE_LLAVE>`. En la distribución anterior ese nombre correspondía a la llave autorizada. En la nueva, el mismo nombre apuntaba a una llave generada después y desconocida para los nodos.

Causa. Un nombre de archivo reutilizado con un contenido distinto, combinado con `IdentitiesOnly yes`, que impide a SSH probar otras llaves.

Solución. Se restauró la llave original con otro nombre, se validó que correspondía a la pública autorizada y se fijó en `~/.ssh/config`. Plantilla: [client-config.example](../config/ssh/client-config.example).

## Verificar una llave sin exponerla

```bash
ls -l ~/.ssh/<NOMBRE_LLAVE>                                   # permisos y propietario
ssh-keygen -lf ~/.ssh/<NOMBRE_LLAVE>                          # formato válido y huella
ssh-keygen -y -f ~/.ssh/<NOMBRE_LLAVE> | cut -d' ' -f2        # cuerpo de la pública derivada
ssh -i ~/.ssh/<NOMBRE_LLAVE> -o IdentitiesOnly=yes <ALIAS>    # probar forzando la identidad
ssh -v <ALIAS> 2>&1 | grep -Ei 'offering|will attempt|denied|accepted'
```

## Diagnóstico en el servidor cuando la llave se ofrece y se rechaza

| Comprobación | Qué indica |
|---|---|
| `journalctl -u sshd -f` durante el intento | Mensaje exacto del rechazo |
| `bad ownership or modes` | Permisos del home, de `.ssh` o de `authorized_keys` demasiado abiertos |
| `ssh-keygen -lf authorized_keys` | Una huella por línea. Error si hay una línea rota por el pegado |
| `AllowUsers` y `PubkeyAuthentication` en `sshd -T` | Restricciones de configuración |
| `restorecon -Rv ~/.ssh` (SELinux) | Contexto incorrecto en archivos copiados |
| Llave agregada con `>` en lugar de `>>` | Se sobrescribieron las llaves previas |

## Errores a evitar

- No editar llaves privadas con `sudo`: el archivo pasa a ser de root y SSH lo rechaza.
- No generar una llave con el nombre por defecto sobre una existente. Usar siempre `-f` con una ruta explícita.
- No pegar llaves privadas con passphrase en chats ni en notas sin cifrar. Si el portapapeles guarda historial, vaciarlo.
- Una llave que pasó por un canal inseguro se trata como expuesta y se rota al recuperar el acceso.

## Procedimientos relacionados

- [Rotación de llaves SSH](../runbooks/rotacion-de-claves-ssh.md)
- [Recuperar el acceso a la instancia en la nube](../runbooks/recuperar-acceso-a-la-instancia.md)

## Lecciones

1. Un handshake válido de WireGuard junto con un rechazo de SSH apuntan a capas distintas. Diagnosticar por capas ahorra tiempo.
2. `IdentitiesOnly yes` es una buena práctica, pero convierte un nombre de archivo equivocado en un fallo total de autenticación.
3. Restringir las llaves con `from=` limita el impacto de una filtración, pero obliga a conectarse siempre por el túnel.
4. Mientras se migra, conservar una vía de acceso físico o de consola a cada nodo evita quedar fuera por un error de configuración.
5. La identidad de administración debe poder reconstruirse sin depender del equipo que se pierde.
