# Plan integral: migración de Admapu a Base Sepolia

> **Estado:** propuesta de implementación.
> **Alcance:** contratos, despliegue, subgraph, frontend y experiencia de wallet.
> **Red objetivo:** Base Sepolia (`chainId: 84532`).
> **Principio:** el resultado debe ser una configuración *multi-chain*, no un redeploy aislado ni direcciones hardcodeadas.

---

## 1. Objetivo

Migrar la versión de pruebas de Admapu desde Ethereum Sepolia a **Base Sepolia**, conservando y conectando correctamente los componentes existentes:

- `CLPc`;
- `MockZKPassportVerifier`;
- `IdentityRegistryAdapter`;
- `ClaimCLPc`;
- `TransportBenefit`;
- `ERC2771Forwarder`;
- indexación mediante subgraph;
- documentación reproducible;
- resolución de nombres legibles —Basenames cuando exista, dirección como fallback—;
- detección clara de red incorrecta;
- una base compatible con patrocinio de gas y account abstraction en una fase posterior.

No se modifican las reglas de negocio de los beneficios durante la migración. Primero se preserva el comportamiento actual y se añade soporte de red/configuración; cualquier cambio de reglas debe ser un trabajo independiente y auditable.

---

## 2. Estado actual verificado

Repositorio: `/home/boris/admapu`

- Branch actual: `main`.
- Hay un cambio pendiente antes de empezar: `A lib/forge-std`. Debe decidirse si se conserva, se commitea o se elimina; no conviene mezclarlo con esta migración.
- Existe una guía de despliegue en `docs/deployments/sepolia.md`.
- El subgraph actual en `subgraph/subgraph.yaml` tiene `network: sepolia` y direcciones de Sepolia hardcodeadas.
- Scripts de despliegue disponibles:
  - `script/Deploy.s.sol`;
  - `script/DeployClaim.s.sol`;
  - `script/DeployTransport.s.sol`;
  - `script/DeployForwarder.s.sol`.

El flujo documentado ya separa el deploy base, claim, beneficio de transporte y forwarder, seguido por el wiring de roles/forwarder y smoke tests. Esa separación se reutiliza en Base Sepolia.

---

## 3. Decisiones de arquitectura

### 3.1 Base Sepolia como red de pruebas

| Campo | Valor |
|---|---|
| Red | Base Sepolia |
| Chain ID | `84532` |
| RPC público | `https://sepolia.base.org` |
| Activo de gas | ETH |
| Explorer | `https://sepolia.basescan.org` |
| Faucet | Enlace oficial de Base Sepolia (dejar documentado y validado al ejecutar) |

Antes de cualquier broadcast:

```bash
export BASE_SEPOLIA_RPC_URL="https://sepolia.base.org"
export DEPLOYER_PK="0x..."
export ADMIN=$(cast wallet address --private-key "$DEPLOYER_PK")

cast chain-id --rpc-url "$BASE_SEPOLIA_RPC_URL"   # debe devolver 84532
cast balance "$ADMIN" --rpc-url "$BASE_SEPOLIA_RPC_URL"
```

### 3.2 Configuración por chain ID

Las direcciones no deben vivir repartidas por componentes ni hardcodeadas en JSX, mappings o scripts. Se centralizan en manifests versionados por red.

Propuesta:

```text
contracts/
  11155111.json             # Ethereum Sepolia, si se mantiene
  84532.json                # Base Sepolia
subgraph/networks/
  sepolia.json
  base-sepolia.json
```

Formato mínimo del manifest de contratos para el frontend:

```ts
export const contracts = {
  84532: {
    clpc: '0x...',
    verifier: '0x...',
    identityRegistry: '0x...',
    claim: '0x...',
    transport: '0x...',
    forwarder: '0x...',
    startBlock: 0,
  },
} as const
```

**Regla de publicación:** las direcciones se agregan al manifest únicamente después de que todas sean verificadas en explorer, estén conectadas entre sí y los smoke tests hayan pasado.

### 3.3 Fuente única de verdad

El orden de autoridad será:

1. broadcast JSON de Foundry como evidencia de deploy;
2. documento `docs/deployments/base-sepolia.md` con block, transacciones y enlaces;
3. manifest de direcciones por red;
4. configuración generada del subgraph;
5. configuración consumida por frontend.

Esto evita que el frontend, el subgraph y la documentación diverjan.

---

## 4. Fases de implementación

## Fase 0 — Preparación, branch y baseline

### Tareas

1. Resolver el cambio pendiente `lib/forge-std` fuera de esta migración o incluirlo explícitamente en un commit separado.
2. Crear una rama desde `main` con la convención del repositorio:

```bash
git checkout main
git pull --ff-only
git checkout -b feat/base-sepolia-migration
```

3. Ejecutar baseline:

```bash
forge build
forge test -vv
```

### Criterio de salida

- árbol de trabajo entendido y sin cambios ajenos mezclados;
- branch creada desde `main`;
- `forge build` y `forge test -vv` pasan antes de modificar código.

---

## Fase 1 — Configuración y documentación reproducible

### Tareas

1. Crear `docs/deployments/base-sepolia.md`, siguiendo el estilo de `docs/deployments/sepolia.md` y escribiéndolo en español.
2. Documentar:
   - chain ID, RPC, ETH de gas, faucet y explorer;
   - variables de entorno;
   - comandos de deploy y rutas `broadcast/.../84532/run-latest.json`;
   - tabla de direcciones, block inicial y hashes de transacciones;
   - instrucciones de verificación del código;
   - wiring post-deploy;
   - smoke tests;
   - despliegue/validación del subgraph;
   - estrategia de Basenames.
3. Añadir un manifest inicial para `84532` con placeholders claramente marcados. No publicar direcciones ficticias como direcciones funcionales.

Variables previstas:

```bash
export BASE_SEPOLIA_RPC_URL="https://sepolia.base.org"
export DEPLOYER_PK="0x..."
export ADMIN=$(cast wallet address --private-key "$DEPLOYER_PK")
export CLAIM_AMOUNT="..."               # considerar los 8 decimales de CLPc
export TRANSPORT_BENEFIT_AMOUNT="..."   # considerar los 8 decimales de CLPc
export FORWARDER_NAME="AdmapuForwarder"
```

### Criterio de salida

Una persona con acceso al RPC, la llave autorizada y ETH de testnet puede repetir el despliegue sin conocimiento implícito.

---

## Fase 2 — Despliegue de contratos en Base Sepolia

### 2.1 Compilar y testear

```bash
forge build
forge test -vv
```

### 2.2 Deploy base: verifier, adapter y token

```bash
forge script script/Deploy.s.sol:Deploy \
  --rpc-url "$BASE_SEPOLIA_RPC_URL" \
  --broadcast -vv

export VERIFIER=$(jq -r '.returns.verifier.value' \
  broadcast/Deploy.s.sol/84532/run-latest.json)
export IDENTITY_REGISTRY_ADAPTER=$(jq -r '.returns.identityRegistryAdapter.value' \
  broadcast/Deploy.s.sol/84532/run-latest.json)
export TOKEN=$(jq -r '.returns.token.value' \
  broadcast/Deploy.s.sol/84532/run-latest.json)
```

### 2.3 Deploy `ClaimCLPc`

Requiere `TOKEN`, `IDENTITY_REGISTRY_ADAPTER` y `CLAIM_AMOUNT`.

```bash
forge script script/DeployClaim.s.sol:DeployClaim \
  --rpc-url "$BASE_SEPOLIA_RPC_URL" \
  --broadcast -vv

export CLAIM=$(jq -r '.returns.claim.value' \
  broadcast/DeployClaim.s.sol/84532/run-latest.json)
```

### 2.4 Deploy `TransportBenefit`

Requiere `TOKEN`, `IDENTITY_REGISTRY_ADAPTER` y `TRANSPORT_BENEFIT_AMOUNT`.

```bash
forge script script/DeployTransport.s.sol:DeployTransport \
  --rpc-url "$BASE_SEPOLIA_RPC_URL" \
  --broadcast -vv

export TRANSPORT=$(jq -r '.returns.transportBenefit.value' \
  broadcast/DeployTransport.s.sol/84532/run-latest.json)
```

En la versión actual, la elegibilidad de transporte combina verificación de ciudadanía chilena desde el registry con una allowlist (`setEligible`). Esta semántica debe preservarse durante la migración.

### 2.5 Deploy `ERC2771Forwarder`

```bash
forge script script/DeployForwarder.s.sol:DeployForwarder \
  --rpc-url "$BASE_SEPOLIA_RPC_URL" \
  --broadcast -vv

export FORWARDER=$(jq -r '.returns.forwarder.value' \
  broadcast/DeployForwarder.s.sol/84532/run-latest.json)
```

### Criterio de salida

Las seis direcciones fueron extraídas desde los broadcasts de `84532` y se pueden consultar en Base Sepolia.

---

## Fase 3 — Wiring, permisos y smoke tests on-chain

### Orden de wiring

1. Otorgar `MINTER_ROLE` a `CLAIM` y `TRANSPORT` en `CLPc`.
2. Programar y ejecutar el cambio de trusted forwarder en `CLAIM` y `TOKEN` según los delays del contrato.
3. Configurar el mismo forwarder en `TRANSPORT`.
4. Confirmar que `TOKEN`, `CLAIM` y `TRANSPORT` apuntan al mismo `FORWARDER`.
5. Cargar un conjunto mínimo de elegibilidad de transporte de prueba.
6. Ejecutar smoke tests y registrar transacciones.

Se reutilizarán los targets existentes del `Makefile` —por ejemplo `grant-claim-minter`, `grant-transport-minter`, `schedule-forwarder`, `schedule-token-forwarder` y checks asociados— sustituyendo el RPC y las direcciones por Base Sepolia.

### Smoke tests mínimos

- `CLPc.identityRegistry()` coincide con `IDENTITY_REGISTRY_ADAPTER`.
- `CLPc` reconoce a `CLAIM` y `TRANSPORT` con `MINTER_ROLE`.
- `trustedForwarder()` coincide en los tres contratos que lo usan.
- una cuenta verificada puede ejecutar un claim autorizado;
- una cuenta no verificada no puede recibir/mintar si el contrato debe bloquearla;
- una cuenta elegible puede reclamar transporte una vez por período;
- una segunda solicitud del mismo período falla;
- pausar los contratos bloquea las rutas esperadas;
- eventos de mint, claim, verificación y revocación aparecen en el explorer.

### Criterio de salida

Todos los checks pasan contra Base Sepolia y los resultados —incluyendo hashes— quedan en el documento de deployment.

---

## Fase 4 — Verificación de contratos y publicación de manifests

### Tareas

1. Verificar los contratos en Basescan con los argumentos correctos de constructor y la versión de compilador usada por Foundry.
2. Añadir enlaces directos a cada contrato y transacción en `docs/deployments/base-sepolia.md`.
3. Completar el manifest `84532` con direcciones reales y `startBlock` igual al primer bloque relevante del despliegue.
4. Revisar que no hay variables privadas, llaves ni datos de usuarios en los archivos versionados.

### Criterio de salida

Cada contrato es navegable en explorer, el manifest refleja las direcciones verificadas y la documentación permite rastrear el origen de cada valor.

---

## Fase 5 — Subgraph multi-red

### Problema actual

`subgraph/subgraph.yaml` está ligado a `network: sepolia`, direcciones y `startBlock` concretos. Duplicarlo manualmente por cada red generaría drift.

### Diseño propuesto

Separar configuración de red y plantilla:

```text
subgraph/
  subgraph.template.yaml
  networks/
    sepolia.json
    base-sepolia.json
  scripts/
    generate-manifest.mjs
```

Ejemplo de `subgraph/networks/base-sepolia.json`:

```json
{
  "network": "base-sepolia",
  "startBlock": 0,
  "MockZKPassportVerifier": "0x...",
  "CLPc": "0x...",
  "ClaimCLPc": "0x..."
}
```

El generador debe producir `subgraph.yaml` a partir de una red explícita, no inferida desde el entorno. También debe validar:

- que las direcciones tengan formato válido;
- que `startBlock` sea entero positivo o cero según el proveedor;
- que la red esté soportada por el proveedor de indexación elegido;
- que no queden placeholders `0x...` en un manifest de release.

### Validación

Desde `subgraph/`:

```bash
npm ci
npm run codegen
npm run build
```

Después, desplegar al proveedor seleccionado y comprobar que indexa los eventos reales de los smoke tests. Consultar al menos `Account`, transferencias/mints y claims mediante GraphQL.

### Criterio de salida

El mismo código de mappings funciona para Sepolia y Base Sepolia, con configuración explícita por red y una consulta GraphQL que devuelve datos de Base Sepolia.

---

## Fase 6 — Frontend: wallet, red y contratos

### 6.1 Definición de chain para wagmi/viem

Añadir Base Sepolia explícitamente a la configuración de chains:

```ts
import { defineChain } from 'viem'

export const baseSepolia = defineChain({
  id: 84532,
  name: 'Base Sepolia',
  nativeCurrency: { name: 'Ether', symbol: 'ETH', decimals: 18 },
  rpcUrls: {
    default: { http: ['https://sepolia.base.org'] },
  },
  blockExplorers: {
    default: {
      name: 'Basescan',
      url: 'https://sepolia.basescan.org',
    },
  },
})
```

Si la versión instalada de `viem` ya exporta `baseSepolia`, se debe preferir ese export oficial en vez de redefinir la red.

### 6.2 Manifest único y hooks seguros

- Cargar contratos por `chainId` desde el manifest central.
- No construir instancias de contrato si falta configuración para la red actual.
- Deshabilitar acciones de escritura cuando la red no sea compatible.
- Exponer un estado `unsupportedChain` o equivalente en los hooks de lectura/escritura.
- Usar ABIs versionados y los mismos nombres de contrato que en el backend/subgraph.

### 6.3 UX mínima requerida

1. **Botón “Cambiar a Base Sepolia”**
   - visible cuando la wallet esté conectada y el `chainId` no sea `84532`;
   - usar `switchChain({ chainId: 84532 })`;
   - si la wallet no tiene la red, ofrecer `addEthereumChain` con la configuración definida;
   - mostrar un error legible si el usuario rechaza el cambio.

2. **Detección de red incorrecta**
   - banner persistente: “Conecta tu wallet a Base Sepolia para continuar.”;
   - no ejecutar `simulateContract`, `writeContract` ni rutas de claim en una red equivocada;
   - mostrar el nombre e ID de la red actual para facilitar soporte;
   - CTA única al cambio de red, sin mensajes técnicos crudos.

3. **Links útiles**
   - faucet de Base Sepolia, abierto en una pestaña nueva;
   - link a Basescan para la address del usuario;
   - links a Basescan para las direcciones de contratos desde la página de estado/configuración.

4. **Identidad legible**
   - mostrar Basename si la wallet tiene uno resuelto;
   - como fallback, mostrar address abreviada (`0x1234…abcd`) y permitir copiar la address completa;
   - nunca tratar un nombre no resuelto como si fuera una address verificable;
   - conservar siempre la address canónica como valor para firmar, consultar y enviar transacciones.

### 6.4 Basenames: alcance realista

Basenames mejora la presentación de identidad, pero **no es un sistema de autorización ni prueba de identidad**. La autorización de claims debe seguir dependiendo de los contratos/registry y de la verificación existente.

Implementación sugerida:

- resolver el nombre en Base mediante la librería/endpoint soportado por la versión de `viem` o servicio de resolución elegido;
- cachear las resoluciones y manejar timeout/error sin bloquear la interfaz;
- no exigir que una persona tenga Basename;
- mostrar `Basename → address abreviada` cuando exista y solo la address abreviada cuando no.

### Criterio de salida

Un usuario puede conectar su wallet, cambiar a Base Sepolia, ver su identidad legible cuando está disponible, revisar explorer/faucet y saber exactamente por qué no puede hacer claim en una red incorrecta.

---

## Fase 7 — Calidad, pruebas y seguridad

### Contratos

- Ejecutar `forge test -vv` como mínimo antes de entregar.
- Mantener y ampliar tests unitarios cuando se cambie configuración o scripts.
- Ejecutar `forge coverage` y resolver cualquier reducción respecto de la meta del repositorio (100%).
- Probar explícitamente permisos, pausas, forwarder, doble claim, cuentas no verificadas y límites por período.

### Subgraph

- `npm ci`, codegen y build exitosos.
- Prueba manual/reproducible de al menos una query contra la indexación de Base Sepolia.

### Frontend

- Tests unitarios para resolver manifest por `chainId` y para los estados “red correcta / incorrecta / no soportada”.
- Test de componente o E2E del botón de cambio de red, sin simular éxito cuando la wallet rechaza la solicitud.
- Validación manual con una wallet limpia y ETH de faucet.

### Revisión de seguridad

- Revisar que `chainId` sea comprobado antes de toda transacción.
- No incluir private keys, RPCs autenticados ni secretos en manifests o documentación.
- Confirmar que los cambios de forwarder respetan los delays y que no se omiten pasos de ejecución.
- No usar Basenames/ENS como sustituto de autenticación, elegibilidad o identidad verificada.

---

## Fase 8 — Preparación para gas sponsorship / account abstraction

Esta fase no bloquea la migración inicial. Se diseña después de tener contratos y UX estables en Base Sepolia.

### Preparar hoy

- Conservar `ERC2771Forwarder` y verificarlo end-to-end.
- Mantener una interfaz de transacción separada de la UI para poder intercambiar el transport posteriormente.
- Registrar métricas de fallos de transacción, falta de ETH y rechazos de wallet.

### Evaluar después

- paymaster/patrocinador de gas;
- límites por usuario, programa y período;
- prevención de abuso y presupuestos;
- compatibilidad con cuentas smart y wallets existentes;
- observabilidad, alertas y mecanismo de apagado seguro.

No activar patrocinio de gas solo por estar en Base: requiere política de gasto, controles anti-abuso, monitoreo y pruebas específicas.

---

## 5. Entregables concretos

1. `docs/plans/migracion-base-sepolia.md` — este plan.
2. `docs/deployments/base-sepolia.md` — runbook reproducible con direcciones reales, bloques, hashes y enlaces de explorer.
3. Manifest de contratos para `84532`, consumible por frontend y subgraph.
4. Configuración de Base Sepolia para Foundry, scripts y variables de entorno documentadas.
5. Subgraph parametrizado por red, build validado y desplegado/indexando Base Sepolia.
6. Integración frontend con:
   - Base Sepolia como chain soportada;
   - botón de cambio de red;
   - bloqueo/detección de red incorrecta;
   - links de faucet y explorer;
   - Basename opcional con fallback seguro a address.
7. Tests de contratos, subgraph y frontend, más evidencia de smoke tests reales on-chain.
8. Lista final de direcciones verificadas y sus enlaces de Basescan.

---

## 6. Definition of Done

La migración se considera terminada solamente cuando:

- [ ] los contratos están desplegados en Base Sepolia y verificados en Basescan;
- [ ] las direcciones reales y el bloque inicial están versionados en el manifest;
- [ ] `TOKEN`, `CLAIM` y `TRANSPORT` tienen roles y forwarder correctamente conectados;
- [ ] los smoke tests on-chain pasaron y sus evidencias están documentadas;
- [ ] el subgraph de Base Sepolia compila, despliega e indexa eventos reales;
- [ ] el frontend bloquea acciones en una red incorrecta y puede cambiar a Base Sepolia;
- [ ] el frontend ofrece faucet/explorer y resuelve Basename cuando existe, con fallback a address;
- [ ] `forge test -vv` pasa y la cobertura mantiene la meta del repositorio;
- [ ] no hay secretos ni direcciones provisionales presentadas como producción;
- [ ] la documentación en `docs/` está en español y permite reproducir el resultado.

---

## 7. Riesgos y controles

| Riesgo | Control |
|---|---|
| Direcciones distintas entre frontend, subgraph y documentación | Un manifest central por chain ID y publicación posterior a smoke tests. |
| Usuario firma en la red equivocada | Guard de `chainId`, banner y CTA de cambio antes de cada write. |
| Contrato desplegado pero mal configurado | Checklist de roles, forwarder, pausas y claims reales. |
| Indexación incompleta por `startBlock` incorrecto | Tomar el bloque desde el broadcast/receipt y probar consultas contra eventos reales. |
| Basename ausente o resolución fallida | Fallback a address abreviada; el nombre es decorativo, no de autorización. |
| Patrocinio de gas abusado | Dejarlo fuera del MVP y diseñar política, límites y monitoreo antes de activarlo. |
| Contaminación del branch por `lib/forge-std` pendiente | Resolverlo antes de crear la rama o aislarlo en un commit separado. |
