---
title: "Roadmap 2027"
---

# Admapu: roadmap 2027 (borrador)

_Borrador del 28 de diciembre de 2026. Las decisiones marcadas como propuesta aún no están confirmadas._

## 1. Resumen

Admapu es una PoC experimental, sin fines de lucro y no lista para producción. Meta 2027, solo en **testnet**: demostrar elegibilidad con un documento chileno real y publicar una demo mínima de admisión escolar verificable con datos inventados.

Capacidad: una persona, 4 horas por semana (unas 208 al año). El plan usa **158 horas** y deja **50 de holgura (24%)**.

Resultados que importan:

1. Red decidida con criterios escritos (propuesta: Ethereum Sepolia).
2. Base segura: llaves nuevas y un solo despliegue.
3. ZK real en testnet, o un resultado negativo documentado.
4. Admisión escolar mínima, inspirada en el SAE.

Las tres prioridades (red, ZK, SAE) caben **solo en versión mínima**: sin conectar SAE con ZK, sin app para familias y sin salir de testnet.

## 2. Dónde estamos

En `origin/main` (`ec9c9a0`), `forge test` pasa **43 de 43**. Cobertura de líneas / ramas: total 50,76% / 35,29% (incluye scripts y mocks), `CLPc` 64,62% / 46,43%, `ClaimCLPc` 80% / 33,33%, `TransportBenefit` 71,15% / 50%.

- **Hecho:** ERC-20 con roles, transferencias restringidas y tope anual (`CLPc`); claim único con meta-transacciones (`ClaimCLPc`); timelocks en `CLPc` (PR #17, #32); transporte escolar con allowlist manual (PR #28); despliegue en Sepolia, sitio y webapp con relayer.
- **Parcial:** el verificador es un mock manual; el subgraph apunta a un despliegue antiguo; de Base Sepolia solo existe el plan (PR #34, issue #26).
- **No hecho:** ZK real, revisión externa (issue #27), multisig, fuente real de transporte escolar (issue #29, que no es el SAE).
- **SAE: no hay código.** Existe el post `sae-onchain-admision-escolar-verificable.md`; no encontré contratos, scripts ni ramas con implementación en `admapu`, `web`, `webapp` u `observability`.

`CLPc` tampoco tiene respaldo, canje ni quema: demuestra reglas de elegibilidad, no una paridad.

### Problemas y contradicciones

- **Crítico:** el repositorio público contiene llaves privadas de testnet, incluida la que hoy administra los contratos publicados en ENS y los verifiers.
- `ClaimCLPc` recibe el forwarder en el constructor y **no tiene** `setTrustedForwarder` ni timelock, aunque el `Makefile`, la documentación y el post de abril dicen o suponen que sí.
- Las direcciones no coinciden entre documentos, subgraph y webapp; el `.env.example` de la webapp apunta a un token anterior al endurecimiento de abril.
- `getMintingInfo()` y `availableToMint()` muestran el año anterior hasta el primer mint del año nuevo (reproducido con un test).
- `AGENTS.md` exige 100% de cobertura; no se cumple y el CI no la mide.
- `docs/token-roles.md` niega que haya timelocks; el post de marzo menciona burning y rol de burner, que no existen.
- `TransportBenefit` cambia admin y forwarder sin timelock.
- `ClaimCLPc` y `TransportBenefit` fijan su registry: cambiarlo en `CLPc` no los actualiza.

## 3. Plan por trimestre

S: hasta 12 h; M: 13 a 30 h; L: más de 30 h. Son estimaciones sin historial de tiempos.

| Trimestre | Hitos (horas) | Total |
|---|---|---|
| T1 | 1. Red (10), 2. Base segura (18), 3. Prueba con pasaporte (14) | 42 |
| T2 | 4. ZK real (40) | 40 |
| T3 | 4. ZK real, cierre (8); 5. SAE (32) | 40 |
| T4 | 5. SAE, cierre (24); 6. Cierre del año (12) | 36 |
| **Año** | 158 h + 50 h de holgura = 208 h | **158** |

### Hito 1. Decidir la red (T1, S, 10 h)

Va primero porque red y verificador se condicionan. **Obligatorio:** un verificador desplegado que soporte un documento chileno y se pueda probar en testnet. **Deseable:** bajo costo, gas patrocinado, herramientas, poca migración y madurez.

| Criterio | Ethereum | Base | Celo |
|---|---|---|---|
| Verificador | ZKPassport, mainnet y Sepolia | ZKPassport solo mainnet, **no** Base Sepolia | Self; no ZKPassport |
| Documento chileno | Pasaporte; cédula no | Igual | Self: Chile solo con certificado CSCA; cédula sin confirmar |
| Testnet | Sí, con mocks | No para ZKPassport | Celo Sepolia, con mocks |
| Gas por millón (observado) | US$0,10 | US$0,01 sin costo de L1 | US$0,01 |
| Gas patrocinado | ERC-2771; paymasters no revisados | ERC-2771, CDP Paymaster | ERC-2771, fee abstraction |
| Subgraph | Sí | Sí | Sí |
| Migración | Ninguna | Redeploy | Redeploy y otro verificador |
| Madurez | Alta; Sepolia tiene término anunciado, sin fecha firme | L2 establecida | Self on-chain propio es *legacy*; lo nuevo es un servicio pagado |

**Propuesta, por confirmar:** seguir en **Ethereum Sepolia** en 2027: ya está desplegado y tiene verificador en testnet. Base sería candidata si algún día se evalúa mainnet. PR #34 e issue #26 quedan en pausa hasta que ZKPassport llegue a Base Sepolia. World ID soporta pasaportes chilenos, pero no encontré verificación on-chain de esa credencial en estas tres redes.

**Terminado cuando:** a fin de enero, `docs/` en `main` registra decisión, motivos y condiciones de revisión.

### Hito 2. Base segura (T1, M, 18 h)

Va antes de usar documentos reales o invitar a otras personas. Depende del hito 1.

- **Urgente, primera semana (2 h):** dar por comprometidas las llaves publicadas, crear nuevas, no reutilizar las antiguas en ninguna red y revisar la del relayer. Borrar el archivo no basta: quedan en el historial.
- Corregir las vistas anuales y la documentación de `ClaimCLPc`.
- Redesplegar en Sepolia, forwarder antes que claim. No redesplegar `TransportBenefit`: ocultar su botón.
- Un solo manifest de direcciones para docs y webapp.
- Limitar el relayer (gas, cupo por wallet, errores sin detalle) o apagarlo.

**Terminado cuando:** `cast` muestra que ningún rol vigente usa una llave publicada, los tests pasan y las direcciones coinciden.

### Hito 3. Prueba con un pasaporte real (T1, M, 14 h)

Responde sí o no antes de invertir 48 h. Depende del hito 2 y de un pasaporte vigente con chip.

Generar una prueba ZKPassport ligada a wallet y cadena, y verificarla en Sepolia; si las pruebas reales solo validan en mainnet, simular con `eth_call` o un fork local, sin desplegar ni gastar. Medir gas y datos expuestos. No guardar la prueba en el repo.

**Terminado cuando:** hay una nota con resultado, gas y decisión. **Si no funciona:** probar Self dentro de las mismas 14 h. Si tampoco sirve, sigue el mock, se publica el resultado negativo, el hito 4 queda en pausa y sus horas pasan a holgura y SAE. Construir un verificador propio no es prioridad este año.

### Hito 4. ZK real en testnet (T2 y T3, L, 48 h)

Reemplaza el marcado manual. Depende de un hito 3 positivo.

- Registry que implemente `IIdentityRegistry` y valide prueba, dominio, scope, wallet, chain ID, nacionalidad `CHL` y vigencia (18 h).
- Un documento, una wallet, con identificador único con sal; sin nombre ni número de documento. Sin recuperación de wallet (6 h).
- Flujo mínimo en la webapp (16 h).
- Reconectar `CLPc` (timelock de 2 días), redesplegar `ClaimCLPc` y documentar límites (8 h).

**Terminado cuando:** una wallet verificada con pasaporte real (o mock, declarándolo, si Sepolia no permite otra cosa) hace claim, y los tests rechazan wallet no verificada, prueba repetida y prueba ajena.

**Límites a publicar:** la cédula no está soportada por ZKPassport; la unicidad es por documento, no por persona (un pasaporte renovado cambia de identificador); ZKPassport declara no tener auditoría externa.

### Hito 5. Admisión escolar verificable mínima (T3 y T4, L, 56 h)

Cualquiera recalcula una asignación ficticia y comprueba un caso. **No reemplaza el SAE ni está conectada a él. Solo datos sintéticos**, ninguno de niñas, niños o apoderados reales. Depende del hito 2, no de ZK.

- Reglas simplificadas y sus diferencias con las oficiales: hermanos, 15% de estudiantes prioritarios, hijos de funcionarios, exalumnos (6 h).
- Aceptación diferida off-chain, desempate con semilla pública y tests (20 h).
- Datos sintéticos, raíces Merkle y pruebas individuales (10 h).
- Contrato `AdmissionProcess`: estados y raíces (14 h).
- Guía y verificador por línea de comandos o página estática (6 h).

**Terminado cuando:** desde un clon limpio un comando reproduce las raíces; cada caso sintético se valida contra Sepolia y uno alterado falla.

Para una etapa posterior: credenciales, ZK de prioridades, commitments de apoderados, lista de espera, impugnaciones y una app para familias.

### Hito 6. Cierre del año (T4, S, 12 h)

Actualizar README y docs, revisar lo nuevo con Slither (no es una auditoría), publicar qué se logró y qué no, y registrar la decisión sobre mainnet. **Terminado cuando:** post, docs y despliegue coinciden.

### Si el tiempo no alcanza

Recortar en este orden: (1) página de verificación del SAE; (2) regla del 15% y casos especiales, declarándolo; (3) flujo ZK en la webapp, queda un script; (4) contrato `AdmissionProcess`, quedan cálculo y Merkle. La rotación de llaves no se recorta, y ZK va antes que SAE.

## 4. Puntos de decisión

| Cuándo | Go | No-go |
|---|---|---|
| Enero: red | Cumple los criterios obligatorios | Reabrir comparación |
| Marzo: ZK | La prueba real valida sin exponer datos de más | Mock y resultado negativo |
| Junio: SAE | El saldo cubre las 56 h y algo de holgura | Aplicar recortes |
| Antes de invitar a terceros | Llaves nuevas, relayer limitado, aviso de privacidad | Solo demo propia |
| Diciembre: mainnet | Todas las condiciones siguientes | Seguir en testnet y registrar qué falta |

**Llegar a mainnet es un objetivo, pero no una prioridad para 2027.** Antes de dar ese paso se necesita todo esto: una institución que lo opere y responda; auditoría externa de contratos y verificador; análisis legal (emisión y respaldo, Ley 21.521, Banco Central, datos personales); multisig y una segunda persona; presupuesto; y recuperación y revocación. Hoy no se cumple ninguna de estas condiciones, y avanzar en ellas también acerca el objetivo.

No se ha contactado a ninguna institución. Hacerlo es opcional, no una dependencia: máximo 4 h de la holgura en T4.

## 5. No es prioridad para 2027

Lo siguiente no está descartado. La intención es trabajar para lograrlo, pero con 4 horas por semana van primero la red, la prueba ZK y la admisión escolar. Si aparece tiempo o ayuda, algo de esta lista puede adelantarse, salvo mainnet, que además depende de las condiciones de la sección 4.

- Mainnet, con respaldo y canje.
- Despliegue en Base o Celo, salvo que cambie la decisión del hito 1.
- Transporte escolar con una fuente de datos real (issue #29) y nuevos programas sociales.
- DAO, upgradeability, account abstraction, paymaster y x402.
- App de admisión escolar para familias.
- Calendario de 365 días (issue #33): por ahora queda como limitación, porque no bloquea las prioridades.
- Más subgraph y métricas, y 100% de cobertura en el código antiguo.
- Verificador ZK propio e integración con ClaveÚnica (disponible para organismos del Estado).

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| Llaves expuestas | Hito 2; llaves fuera del repo; buscar secretos antes de cada release |
| ZKPassport falla o cambia | Prueba temprana, interfaz `IIdentityRegistry`, salida negativa |
| Exclusión de quienes no tienen pasaporte | Declararlo; no presentarlo como acceso universal |
| Privacidad: datos en calldata, identificador que el emisor podría reconstruir | Revelar lo mínimo, usar sal, solo voluntarios informados |
| Fin de Sepolia en 2027 | Seguir anuncios; despliegue reproducible; migrar solo si el verificador existe en el reemplazo |
| Regulación de stablecoins en consulta por etapas | Testnet sin valor económico; revisar en junio y diciembre |
| Ley 21.719 rige desde el 15 de octubre de 2027 (Ley 21.855) | No recolectar datos; revisar el flujo antes. Mientras, rige la normativa vigente |
| Confusión con el SAE oficial | Aviso visible en demo y post |
| Una sola persona | Hitos utilizables por sí solos, decisiones escritas, holgura y orden de recorte |

Nada de esto es asesoría legal.

## 7. Indicadores

- 0 roles vigentes con llaves publicadas.
- 1 manifest, coincidente con docs y webapp.
- Red, ZK, SAE y mainnet con decisión registrada.
- Resultado de la prueba con pasaporte publicado, positivo o negativo.
- 0 datos personales guardados o publicados en claro por el proyecto.
- 100% de los casos sintéticos del SAE reproducibles desde un clon limpio.
- Contratos nuevos con 90% o más de cobertura de líneas y ramas.
- Horas reales contra estimadas, cada trimestre.

## 8. Supuestos y preguntas abiertas

**Supuestos sin confirmar:** costo de infraestructura cercano a cero (como dice el post de febrero), sin colaboradores, pasaporte vigente y teléfono con NFC.

1. ¿Se confirma Ethereum Sepolia?
2. ¿Hay un pasaporte con chip y un teléfono compatible para la prueba?
3. ¿Es aceptable que la primera versión excluya la cédula?
4. ¿Hay presupuesto para RPC u otros servicios, y cuánto?
5. ¿Se puede apagar el transporte mientras tanto?
6. ¿El relayer está activo y con qué llave?
7. ¿El SAE es una demo técnica o material para discutir política pública?

## 9. Fuentes

Consultadas el 28 de diciembre de 2026. Contratos desplegados y precios de gas (0,064 gwei en Ethereum, 0,006 en Base, 203 en Celo) se revisaron con `cast` por RPC público; ETH (US$1.532) y CELO (US$0,050) según CoinGecko.

**Verificadores**
- ZKPassport, redes desplegadas e interfaz: https://docs.zkpassport.id/getting-started/onchain
- ZKPassport, limitaciones y auditorías: https://docs.zkpassport.id/limitations
- ZKPassport, dev mode: https://docs.zkpassport.id/getting-started/dev-mode
- ZKPassport, identificador único: https://docs.zkpassport.id/faq
- ZKPassport, soporte por país (`CHL`: pasaporte 1, cédula 0): https://github.com/zkpassport/zkpassport-packages/blob/main/packages/registry-sdk/src/document-support-rules.json
- Self, países: https://docs.self.xyz/docs/self-enterprise/reference/supported-countries/
- Self Pass (*legacy*): https://docs.self.xyz/docs/self-pass/
- Self, contratos: https://github.com/selfxyz/self-docs/blob/main/self-pass/contracts/deployed-contracts.md
- Self en Celo: https://docs.celo.org/build/build-with-self
- World ID en Chile (1 de diciembre de 2025): https://world.org/blog/announcements/new-world-id-passport-credential-launches-access-wld-tokens
- World ID on-chain: https://docs.world.org/world-id/idkit/onchain-verification

**Redes**
- The Graph, registro de redes: https://networks-registry.thegraph.com/TheGraphNetworksRegistry.json
- CDP Paymaster: https://docs.cdp.coinbase.com/paymaster/introduction/welcome
- Celo fee abstraction: https://docs.celo.org/build/fee-abstraction
- Ethereum Foundation, fin previsto de Sepolia (18 de marzo de 2025; la fecha no se cumplió): https://blog.ethereum.org/2025/03/18/hoodi-holesky
- Estado del reemplazo (fuente secundaria, 29 de noviembre de 2026): https://www.testnetly.com/blog/ethereum-testnets-sepolia-hoodi

**Chile**
- Registro Civil, nuevos documentos (3 de diciembre de 2024): https://www.consulado.gob.cl/registro-civil-conoce-los-nuevos-documentos-de-identificacion
- ClaveÚnica, integración: https://wikiguias.digital.gob.cl/Manuales/Integraci%C3%B3n_Clave%C3%9Anica y https://wikiguias.digital.gob.cl/documentos/guia_tecnica_de_integracion_a_claveunica__8.pdf
- Ley 21.855, postergación de la Ley 21.719 (24 de noviembre de 2026; estudio jurídico): https://www.carey.cl/se-publica-ley-que-posterga-la-entrada-en-vigencia-de-la-ley-de-proteccion-de-datos-personales-al-15-de-octubre-de-2027-y-amplia-el-consejo-directivo-de-la-agencia/
- Banco Central, informe de sistemas de pago (agosto de 2026; visto solo en el resultado de búsqueda): https://www.bcentral.cl/contenido/-/detalle/publicaciones/politica-financiera/informe-de-sistemas-de-pago-agosto-2026
- Banco Central, consulta por etapas (prensa, 3 de diciembre de 2026): https://www.ebankingnews.com/2026/12/03/banco-central-de-chile-alista-regulacion-para-impulsar-el-pix-chileno-y-las-stablecoins/
- Ley 21.521: https://nuevo.leychile.cl/navegar?idNorma=1187323 (vista solo en el resultado de búsqueda)
- SAE, criterios de prioridad: https://www.ayudamineduc.cl/ficha/criterios-de-prioridad

**Sin confirmar:** que un pasaporte chileno real valide en Sepolia; soporte de la cédula nueva en Self; gas de una verificación ZK; estado actual de la app en producción y de su relayer; que la consulta del Banco Central sobre stablecoins ya esté publicada.
