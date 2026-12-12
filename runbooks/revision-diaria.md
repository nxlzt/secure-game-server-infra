# Revisión diaria

Se usa durante la caracterización de una etapa de apertura (3 días).

## En el nodo de borde

```bash
scripts/security/revision-borde.sh
```

Revisa los contadores de límites que se activaron, las decisiones de CrowdSec y las IP únicas por día.

## En el nodo servidor

```bash
scripts/security/revision-servidor.sh <IP_DE_PRUEBA>
```

Muestra los bloqueos de salida no previstos (ignorando las pruebas deliberadas) y el uso de memoria de los contenedores.

## Qué hacer con lo que aparece

| Hallazgo | Acción |
|---|---|
| Un contador de límite sube con tráfico legítimo | Ajustar el umbral y registrar el cambio |
| Una IP legítima aparece baneada | Añadirla a la lista blanca de CrowdSec y al conjunto `allow` |
| Un bloqueo de salida que no corresponde a una prueba | Investigar antes de ampliar permisos |
| Memoria por encima del 80 % del límite | No pasar a la siguiente etapa |
