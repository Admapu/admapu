# Reemplazo de la llave de administración en Sepolia

Las llaves privadas publicadas en `docs/dev/DevNotes.md` se consideran comprometidas. Una de ellas corresponde a `0x7a64e4a47A4B1982bB1ab51D177a30E39f3B959A`, administradora del despliegue anterior.

Esta guía crea una wallet nueva y redespliega el stack completo. No se transfiere la administración del despliegue anterior: `CLPc` exige esperar 2 días, y durante ese plazo cualquiera con la llave antigua podría interferir.

> No pegues llaves ni frases mnemónicas en chats, issues, PRs ni archivos del repositorio.

## 1. Crear las wallets nuevas

Se necesitan dos wallets distintas, creadas desde una frase mnemónica nueva: una administradora y otra para el relayer.

La administradora se guarda cifrada con Foundry. El comando pide la llave y una contraseña sin mostrarlas:

```bash
cast wallet import admapu-admin --interactive
export ADMIN=$(cast wallet address --account admapu-admin)
echo "$ADMIN"
```

`ADMIN` no puede ser ninguna de estas direcciones:

- `0x61422A92EE8361122fF156AA822045661a7595e8`
- `0x7a64e4a47A4B1982bB1ab51D177a30E39f3B959A`
- `0xc30657e2Ebb1Bca9E00472D418aaD0D74a884B6e`
- `0x3fAA84317042E8C8aee32172bA1349629e836a5B`

Respalda la frase fuera de este computador antes de seguir.

## 2. Mover el ETH de Sepolia

Esta es la última vez que se usa la llave antigua. `--interactive` la pide sin dejarla en el historial de la terminal:

```bash
export SEPOLIA_RPC_URL="..."
cast send "$ADMIN" --value 9.9ether --rpc-url "$SEPOLIA_RPC_URL" --interactive
cast balance "$ADMIN" --ether --rpc-url "$SEPOLIA_RPC_URL"
```

Después, envía una parte a la wallet nueva del relayer:

```bash
cast send "<DIRECCION_RELAYER>" --value 1ether --rpc-url "$SEPOLIA_RPC_URL" --account admapu-admin
```

## 3. Preparar el entorno

Borra `DEPLOYER_PK` y las direcciones antiguas (`ADMIN`, `TOKEN`, `CLAIM`, `TRANSPORT`, `VERIFIER`, `IDENTITY_REGISTRY_ADAPTER`, `FORWARDER`) de tu `.env`. El `Makefile` lee ese archivo y sus valores tienen prioridad sobre los exportados en la terminal.

```bash
unset DEPLOYER_PK
export CLAIM_AMOUNT="1000000000000"               # 10.000 CLPc
export TRANSPORT_BENEFIT_AMOUNT="5000000000000"   # 50.000 CLPc
export FORWARDER_NAME="AdmapuForwarder"

forge build
forge test -vv
```

## 4. Desplegar

El forwarder va antes que `ClaimCLPc`, porque queda fijo en su constructor. Cada comando pide la contraseña de la wallet.

```bash
SIGN=(--rpc-url "$SEPOLIA_RPC_URL" --account admapu-admin --sender "$ADMIN" --broadcast -vv)
RUN=11155111/run-latest.json

forge script script/Deploy.s.sol:Deploy "${SIGN[@]}"
export VERIFIER=$(jq -r '.returns.verifier.value' broadcast/Deploy.s.sol/$RUN)
export IDENTITY_REGISTRY_ADAPTER=$(jq -r '.returns.identityRegistryAdapter.value' broadcast/Deploy.s.sol/$RUN)
export TOKEN=$(jq -r '.returns.token.value' broadcast/Deploy.s.sol/$RUN)

forge script script/DeployForwarder.s.sol:DeployForwarder "${SIGN[@]}"
export FORWARDER=$(jq -r '.returns.forwarder.value' broadcast/DeployForwarder.s.sol/$RUN)

forge script script/DeployClaim.s.sol:DeployClaim "${SIGN[@]}"
export CLAIM=$(jq -r '.returns.claim.value' broadcast/DeployClaim.s.sol/$RUN)

forge script script/DeployTransport.s.sol:DeployTransport "${SIGN[@]}"
export TRANSPORT=$(jq -r '.returns.transportBenefit.value' broadcast/DeployTransport.s.sol/$RUN)
```

Guarda las direcciones, porque se necesitan de nuevo dos días después:

```bash
for v in ADMIN VERIFIER IDENTITY_REGISTRY_ADAPTER TOKEN FORWARDER CLAIM TRANSPORT; do echo "export $v=\"${!v}\""; done
```

El último comando es para bash. En zsh, reemplaza `${!v}` por `${(P)v}`.

## 5. Conectar los contratos

```bash
make grant-claim-minter
make grant-transport-minter
make set-transport-forwarder
make schedule-token-forwarder
```

Comprobar:

```bash
make check-admin
make check-claim-minter
make check-transport-minter
make check-forwarder-match
make check-transport-forwarder-match
make check-token-forwarder-pending
```

`check-admin` debe mostrar solo `OK`, y los demás `true`. El último muestra el forwarder nuevo y la fecha desde la que se puede activar.

## 6. Dos días después

```bash
make execute-token-forwarder
make check-token-forwarder-match
```

Hasta este paso no funcionan las transferencias de CLPc sin gas. Los claims sin gas sí.

## 7. Actualizar las direcciones

- [ ] ENS: `admin`, `mockzk`, `identity`, `clpc`, `claimclpc`, `transport` y `forwarder` bajo `admapu.eth`, con la wallet dueña del nombre
- [ ] `docs/deployments/sepolia.md`
- [ ] Webapp: direcciones públicas y `RELAYER_PRIVATE_KEY` nueva, como secreto en Cloudflare
- [ ] Subgraph: direcciones y `startBlock`
- [ ] Verificación en Blockscout (ver `docs/deployments/sepolia.md`)

## 8. Cerrar

- [ ] `make check-admin` sin errores
- [ ] Claim y transferencia probados desde la webapp
- [ ] Despliegue anterior marcado como abandonado
- [ ] Llaves eliminadas de `docs/dev/DevNotes.md`. Seguirán en el historial de Git, por lo que no se deben volver a usar en ninguna red
