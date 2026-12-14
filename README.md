# JapanImport · Correas (app iOS / Android)

App de mostrador para **reservar o pedir correas de reloj**: captura los datos del
cliente, la marca del reloj y las especificaciones de la correa, recoge la **firma
para confirmar** y, al entregar, la **firma de recibido**. Con cada firma genera un
**PDF** y lo envía al **WhatsApp del cliente**. Todo queda guardado en la nube.

```
┌──────────────────────┐      HTTPS + llave      ┌───────────────────────────────┐
│  App Flutter         │ ──────────────────────▶ │  Backend Floot (nube)          │
│  (iPad / Android)    │   /_api/app/*           │  · Postgres: pedidos, historial│
│  · formulario 4 pasos│                         │  · Almacenamiento privado:     │
│  · firmas            │ ◀── URL prefirmada ───  │    firmas PNG y PDFs           │
│  · PDF (pdf/printing)│ ─── PUT del archivo ──▶ │  · Enlace público del PDF       │
│  · WhatsApp          │                         │    /_api/public/receipt?t=…    │
└──────────────────────┘                         │  · Panel web interno + Excel   │
                                                 └───────────────────────────────┘
```

## Dónde se guardan los datos (y por qué no en Excel)

Los pedidos viven en **Postgres** (base de datos real, en Floot), y las firmas y PDFs
en **almacenamiento privado**. Excel no sirve como base de datos: dos tablets
escribiendo a la vez lo corrompen, no guarda archivos (firmas/PDF) y no tiene
permisos. En su lugar, el **panel web exporta a Excel** cuando lo necesites
(botón «Exportar a Excel»), con una fila por pedido y todas las columnas.

* Panel web (solo tú y quien invites, con inicio de sesión Floot): pedidos, detalle con firmas,
  PDFs, cambio de estado, Excel y llaves de dispositivos.
* Cada tablet/teléfono usa su **propia llave** (`jik_…`); en el servidor solo se guarda
  su hash. Si un equipo se pierde, se revoca en el panel.

## Flujo en la tienda

1. **Nueva correa** → Cliente (nombre, WhatsApp, correo, autorización) → Reloj (marca,
   modelo, referencia) → Correa (material, ancho de asas y hebilla, largo, color, costura,
   cierre, herrajes, liberación rápida, cantidad, notas) → Importe y **firma para confirmar**.
2. La app guarda el pedido, sube la firma, genera el **PDF del pedido** (folio
   `CR-26-00001`, tablas, condiciones, firma y QR) y lo sube.
3. **Enviar por WhatsApp**: abre el chat del cliente con el mensaje y el enlace al PDF ya
   escritos; el vendedor pulsa *Enviar*. También se puede **compartir el archivo PDF**.
4. Estados: Confirmado → En proceso → Lista para entrega (ofrece avisar por WhatsApp).
5. **Registrar entrega** → firma de recibido (y confirmación del saldo) → **PDF de entrega**
   con las dos firmas → WhatsApp.

### Sobre el envío automático por WhatsApp

WhatsApp no deja que otra app adjunte un archivo a un número concreto. Por eso la app
abre el chat ya escrito (un toque) o comparte el PDF. Para que salga **solo, sin tocar
nada**, hace falta la **API de WhatsApp Business (Cloud API de Meta)**: cuenta de
Meta Business verificada, un número dedicado y una plantilla aprobada. El backend ya
tiene el enlace público del PDF, así que se puede añadir un endpoint que lo envíe.

## Requisitos

| Herramienta | Para qué | Estado en esta PC |
|---|---|---|
| Flutter SDK (stable) | compilar | instalado en `C:\Users\leois\dev\flutter` |
| VS Code + extensiones **Flutter** y **Dart** | editar y depurar | VS Code instalado |
| Android Studio (SDK, NDK 28.2 y emulador) o un Android por USB | APK / Play Store | instalado |
| Codemagic (o una Mac con Xcode) | iOS / TestFlight | iOS no se compila en Windows: ver abajo |

Si la compilación de Android pide el **NDK 28.2** y no lo descarga solo, instálalo con
la herramienta nueva de Android (el `sdkmanager` clásico ya no lo instala):

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\android.exe" sdk install ndk/28.2.13676358
```

Añade Flutter al PATH (una vez, en PowerShell):

```powershell
[Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path","User") + ";$env:USERPROFILE\dev\flutter\bin", "User")
```

## Ejecutar

```powershell
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

`config/dev.json` (no se sube a git) trae la dirección del servidor y la llave de
desarrollo. Sin él, la app pide ambos datos en **Ajustes**. Plantilla:
`config/dev.example.json`.

En VS Code: abre la carpeta, elige el dispositivo abajo a la derecha y pulsa F5
(la configuración de `.vscode/launch.json` ya pasa `config/dev.json`).

### Un solo código para iPhone y Android

Todo `lib/` es el mismo código en ambas plataformas; Flutter adapta solo lo que
cada sistema hace distinto (gesto de regresar, rebote al desplazar, flecha «<»).
Cuidados propios de iPhone que ya están resueltos:

- Los teclados numérico y de teléfono de iOS no tienen tecla para cerrarse:
  tocar fuera del campo o desplazar la pantalla lo cierra.
- En iPad la hoja de compartir sale junto al botón que la abrió (sin eso, la app se cierra).
- En la entrega, el gesto de deslizar desde el borde está desactivado para no
  perder la firma; la flecha de regresar pide confirmación si ya hay firma.
- Los menús del sistema (compartir, imprimir) salen en español.

Para ver el comportamiento de iPhone en el emulador de Android (solo depuración):

```powershell
flutter run --dart-define-from-file=config/dev.json --dart-define=SIMULATE_IOS=true
```

Con la navegación por gestos de Android, el deslizamiento desde el borde lo toma
el sistema; para probar el de iPhone, cambia el emulador a botones de navegación.

## Compilar para tiendas

```powershell
flutter build appbundle --release      # Android → Google Play
flutter build apk --release            # Android → instalar directo
```

Identificadores: iOS `com.japanimport.japanimportCorreas`, Android
`com.japanimport.japanimport_correas`. El ícono propio (reloj con correa) se genera con `python tool/make_icon.py` y
`dart run flutter_launcher_icons` (ver comentario en `pubspec.yaml`). Antes de subir
a Google Play falta firmar Android con tu keystore: hoy el APK de release usa la
firma de depuración, válida para instalar a mano pero no para Play.

## iOS con Codemagic (sin Mac)

`codemagic.yaml` define cuatro flujos; todos corren `flutter analyze` y las
pruebas antes de compilar:

| Flujo | Para qué | ¿Cuenta de Apple Developer? |
|---|---|---|
| **iOS · Simulador (Appetize)** | ver la app en un iPhone simulado en el navegador | no |
| **iOS · Sin firmar (Sideloadly)** | instalarla en tu iPhone con un Apple ID gratis (7 días) | no |
| **iOS · TestFlight** | uso diario en los iPhone de la tienda | sí, 99 USD/año |
| **Android · APK** | instalar en Android | no |

Los cuatro necesitan el grupo de variables **`backend`** en Codemagic (paso 4 de
TestFlight, más abajo).

### Ver la app en un iPhone simulado (Appetize)

1. En Codemagic, *Start new build* → **iOS · Simulador (Appetize)**.
2. Al terminar, descarga `JapanImport-Correas-simulador.zip` de *Artifacts*.
3. Entra a **appetize.io**, crea una cuenta gratis → *Upload* → sube el `.zip`
   (plataforma iOS). Abre la app y elige un modelo de iPhone.

Appetize es un servicio externo y su enlace lo puede abrir quien lo tenga. Por
eso este flujo **nunca incluye `API_KEY`**: usa `DEMO_API_KEY` si la defines
(crea en el panel web, pestaña *Dispositivos*, una llave llamada «Appetize»
para poder revocarla sola) o ninguna, y entonces la pegas en **Ajustes** al
abrir la sesión.

### Instalarla en tu iPhone sin cuenta de pago (Sideloadly)

1. En Codemagic, *Start new build* → **iOS · Sin firmar (Sideloadly)**, y descarga
   `JapanImport-Correas-sin-firmar.ipa`.
2. En la PC instala **iTunes** (versión de apple.com, no la de Microsoft Store, si
   Sideloadly no detecta el iPhone) y **Sideloadly** (sideloadly.io).
3. Conecta el iPhone por cable, ábrelo y acepta «Confiar en esta computadora».
4. En Sideloadly arrastra el `.ipa`, escribe tu Apple ID y pulsa *Start*. Tu
   contraseña la escribes tú en Sideloadly; no la compartas con nadie más.
5. En el iPhone: *Ajustes → General → VPN y gestión de dispositivos* → confía en
   tu Apple ID. En iOS 16 o más nuevo, activa también *Ajustes → Privacidad y
   seguridad → Modo de desarrollador* y reinicia.

Con un Apple ID gratis la app deja de abrir a los **7 días** (repite el paso 4) y
caben máximo 3 apps instaladas así. Sirve para probar, no para la tienda.

### TestFlight (con Apple Developer)

1. **Apple Developer Program** (99 USD/año) en developer.apple.com/programs.
2. **App Store Connect** → Apps → **+** → Nueva app, con el identificador
   `com.japanimport.japanimportCorreas`. Luego en Users and Access →
   Integrations → **App Store Connect API**, crea una llave con rol *App Manager*
   y descarga el archivo `.p8` (solo se descarga una vez). Anota *Issuer ID* y *Key ID*.
3. **Sube el repositorio** a GitHub, GitLab o Bitbucket (privado).
4. **Codemagic** (codemagic.io, entra con tu cuenta de GitHub):
   - *Teams → Integrations → Developer Portal*: agrega la llave `.p8` con el nombre
     exacto **`JapanImport ASC`**.
   - *Add application* → elige el repositorio → tipo **Flutter App (via codemagic.yaml)**.
   - *Environment variables*: crea el grupo **`backend`** con `API_BASE_URL`
     (la dirección del servidor) y, opcional, `API_KEY` marcada como **Secret**.
     Si la dejas vacía, cada iPhone pega su propia llave en **Ajustes** (recomendado:
     así puedes revocar un teléfono sin afectar a los demás).
   - *Start new build* → flujo **iOS · TestFlight**.
5. **En el iPhone**: instala **TestFlight** de la App Store, acepta la invitación
   (App Store Connect → TestFlight → testers internos) e instala la app.

La primera subida tarda unos minutos más en aparecer en TestFlight mientras Apple
la procesa. Cada compilación nueva llega como actualización.

## Estructura

```
lib/
  main.dart                 arranque, tema, idioma es-MX
  app/theme.dart            paleta y tipografías (Archivo, Archivo Narrow, IBM Plex Mono)
  app/settings.dart         ajustes (llave en almacén seguro)
  app/app_scope.dart        acceso a ajustes y API
  data/models.dart          pedido, estados, borrador, formatos MX
  data/catalog.dart         opciones del formulario (marcas, materiales, medidas…)
  data/api_client.dart      API en la nube + subida directa de archivos
  services/pdf_service.dart comprobante PDF (carta)
  services/order_flow.dart  pasos: guardar → firma → PDF → subir
  services/whatsapp_service.dart  mensajes y apertura de WhatsApp
  ui/screens/…              inicio, nueva correa, detalle, entrega, éxito, ajustes
  ui/widgets/…              firma, tablas de ficha, estado, selector de opciones
```

## Backend (Floot)

Proyecto «JapanImport · Pedidos de correas». Endpoints para la app:

| Método | Ruta | Uso |
|---|---|---|
| GET | `/_api/app/ping` | probar la llave |
| GET | `/_api/app/orders/list?q=&status=` | lista + conteo por estado |
| GET | `/_api/app/orders/get?id=` | detalle, historial y URLs firmadas |
| POST | `/_api/app/orders/create` | crear (idempotente con `clientRequestId`) |
| POST | `/_api/app/orders/status` | cambiar estado (no «entregado») |
| POST | `/_api/app/files/upload-url` | URL prefirmada para firma/PDF |
| POST | `/_api/app/files/attach` | registrar el archivo (la firma de recibido cierra el pedido) |
| GET | `/_api/public/receipt?t=&doc=` | enlace del cliente al PDF |

Todas las de `/app/` piden la cabecera `x-api-key`.
