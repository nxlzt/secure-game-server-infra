# Transferir archivos entre nodos

El SSH del nodo servidor solo escucha en la IP del túnel, así que la copia se hace desde el nodo de control (modelo pull).

## Pasos

1. Buscar secretos en el origen antes de copiar:

   ```bash
   grep -rIlE "PRIVATE KEY|api[_-]?key|token|password|secret" ~/Documentos 2>/dev/null
   find ~/Documentos \( -name ".env*" -o -name "*.pem" -o -name "id_*" \) 2>/dev/null
   ```

2. Simulacro, que lista los cambios sin copiar nada:

   ```bash
   rsync -avh --dry-run <USUARIO>@<NODO>:~/Documentos/ ~/Documentos/
   ```

3. Copia real:

   ```bash
   rsync -avh --progress <USUARIO>@<NODO>:~/Documentos/ ~/Documentos/
   ```

4. Verificación por checksum. No debe listar archivos pendientes:

   ```bash
   rsync -avhn --checksum <USUARIO>@<NODO>:~/Documentos/ ~/Documentos/
   ```

La barra final en el origen copia el contenido del directorio. No se usa `--delete`, para no borrar nada en el destino.

## Si falla con protocol version mismatch

```
protocol version mismatch -- is your shell clean?
```

`rsync` usa la entrada y salida de la sesión SSH para su protocolo. Si el shell remoto imprime texto al iniciar una sesión no interactiva, ese texto corrompe la conexión.

Diagnóstico:

```bash
ssh <USUARIO>@<NODO> true | cat -A | head
```

Solución: añadir al inicio de `~/.bashrc` remoto, antes de cualquier comando que imprima:

```bash
[[ $- != *i* ]] && return
```

Comprobación (debe devolver 0):

```bash
ssh <USUARIO>@<NODO> true | wc -c
```

Cambiar a `scp` no resuelve la causa: `scp`, `sftp` y `tar` sobre SSH también arrancan el shell remoto. El mismo riesgo afecta a los respaldos con restic sobre SFTP, por lo que conviene repetir esta comprobación tras tocar los archivos de inicio del shell.
