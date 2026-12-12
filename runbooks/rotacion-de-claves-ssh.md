# Rotación de llaves SSH

Usar cuando se rota por política o cuando una llave pasó por un canal inseguro.

1. Generar una llave nueva con ruta explícita:

   ```bash
   ssh-keygen -t ed25519 -a 100 -f ~/.ssh/<NUEVA_LLAVE> -C "<COMENTARIO>"
   ```

2. Agregarla al `authorized_keys` de cada nodo con `>>` (nunca `>`) y con la restricción de origen:

   ```text
   from="<IP_CONTROL>" ssh-ed25519 AAAA... <COMENTARIO>
   ```

3. Verificar el acceso a todos los nodos con la llave nueva.
4. Identificar la llave antigua por huella (`ssh-keygen -lf ~/.ssh/authorized_keys`) y borrar esa línea en cada nodo. Borrar también la llave privada anterior.
5. Guardar una copia de la nueva en un contenedor cifrado o en un gestor de contraseñas.

No editar llaves privadas con `sudo` y no pegarlas en chats o notas sin cifrar.
