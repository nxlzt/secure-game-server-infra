# Automatización

Este directorio reúne lo que ya se puede repetir sin pasos manuales.

| Elemento | Qué hace | Estado |
|---|---|---|
| ansible/prepare-server-node.yml | Prepara un nodo servidor nuevo: usuario sin privilegios, directorios, quadlets, orden de arranque con WireGuard y firewall | Borrador basado en el procedimiento manual de docs/migracion-del-nodo-servidor.md |
| ../scripts/backup | Respaldo cifrado con quiescencia, retención y verificación | En uso |
| ../scripts/systemd | Servicio y temporizador del respaldo | En uso |
| ../scripts/security | Revisiones diarias del borde y del servidor | En uso |

## Uso del playbook

```bash
cd automation/ansible
cp inventory.example.ini inventory.ini      # editar con las direcciones reales
ansible-playbook -i inventory.ini prepare-server-node.yml --check --diff
ansible-playbook -i inventory.ini prepare-server-node.yml
```

El playbook no arranca los contenedores. El arranque se hace por etapas (proxy, servidores y resto) vigilando la memoria, como se describe en la documentación de migración.

El playbook crea la regla de SSH antes de activar el firewall, para no perder el acceso.

## Siguiente paso previsto

Automatizar los pasos que hoy son manuales y dependen de la memoria de quien opera:

- Regenerar las listas de IP permitidas cuando cambie la IP pública (ver runbooks/cambio-de-ip-publica.md).
- Cargar en nftables una lista de dominios permitidos para la salida por el puerto 443.
