# PDF to Markdown — Guía completa

## Tecnologías Apple utilizadas (100% on-device, sin APIs externas)

| Framework    | Uso                                              |
|--------------|--------------------------------------------------|
| **PDFKit**   | Extrae texto de PDFs digitales (nativo del SO)   |
| **Vision**   | OCR neuronal para PDFs escaneados/imagen (Core ML)|
| **SwiftUI**  | Interfaz drag-and-drop                           |

No se envían datos a ningún servidor. Todo procesa en el Mac del usuario.

---

## Requisitos

- macOS 13 Ventura o superior (macOS 15+ para mejor OCR)
- Xcode 15 o superior
- Cuenta Apple Developer (para distribución beta)

---

## 1 · Crear el proyecto en Xcode

1. Abre Xcode → **File › New › Project…**
2. Selecciona **macOS › App** → Next
3. Rellena:

   | Campo                  | Valor                          |
   |------------------------|--------------------------------|
   | Product Name           | `PDFtoMarkdown`                |
   | Team                   | Tu equipo de desarrollo        |
   | Organization ID        | `com.tudominio`                |
   | Interface              | SwiftUI                        |
   | Language               | Swift                          |

4. Elige carpeta de destino → **Create**

---

## 2 · Añadir los archivos fuente

Copia los tres archivos Swift de `PDFtoMarkdown/` al grupo del proyecto en Xcode,
**sustituyendo** los que Xcode generó automáticamente:

| Archivo                    | Acción                                   |
|----------------------------|------------------------------------------|
| `PDFtoMarkdownApp.swift`   | Reemplaza el `*App.swift` existente      |
| `ContentView.swift`        | Reemplaza el existente                   |
| `PDFConverter.swift`       | Arrastra como archivo nuevo al proyecto  |

---

## 3 · Configurar Sandbox y permisos

1. Selecciona el **target PDFtoMarkdown** → pestaña **Signing & Capabilities**
2. Haz clic en **+ Capability** → añade **App Sandbox**
3. Activa **User Selected File → Read/Write**

> Vision (OCR) no requiere permisos adicionales: usa Core ML on-device.

---

## 4 · Compilar y probar

```
Product › Run  (⌘R)
```

- Arrastra un **PDF digital** → extrae texto con PDFKit en < 1 segundo
- Arrastra un **PDF escaneado** → OCR con Vision Neural Engine (~2-5 s/página)
- El archivo `.md` se guarda junto al PDF original

---

## 5 · Distribución Beta — TestFlight para Mac

### 5.1 Crear la app en App Store Connect

1. Ve a [appstoreconnect.apple.com](https://appstoreconnect.apple.com)
2. **Mis apps › +** → **Nueva app**

   | Campo              | Valor                          |
   |--------------------|--------------------------------|
   | Plataformas        | macOS                          |
   | Nombre             | `PDF to Markdown`              |
   | Idioma principal   | Español                        |
   | Bundle ID          | `com.tudominio.PDFtoMarkdown`  |
   | SKU                | `pdf-to-markdown-mac`          |

3. Clic en **Crear**

### 5.2 Archivar la app en Xcode

1. **Product › Destination** → **Any Mac (Apple Silicon, if native)**
2. **Product › Archive** — espera a que abra el Organizer

### 5.3 Subir a TestFlight

En el Organizer:

1. Selecciona el archivo recién creado → **Distribute App**
2. Elige **TestFlight & App Store**
3. Sigue el asistente — Xcode firma y sube automáticamente

### 5.4 Activar el build en TestFlight

En App Store Connect → tu app → **TestFlight**:

1. El build aparece "Processing" (~5-15 min)
2. Haz clic en **Manage** junto a "Missing Compliance"
   → la app no usa cifrado propio → selecciona **No** → Guarda
3. Estado pasa a **Ready to Test**

### 5.5 Testers internos (sin revisión de Apple)

1. **TestFlight › Testing interno › +**
2. Añade el build
3. Añade testers por email (deben tener cuenta Apple y TestFlight instalado en Mac)
4. Recibirán email de invitación

### 5.6 Testers externos (requiere revisión beta ~1 día)

1. **TestFlight › Testing externo › +** → nuevo grupo o enlace público
2. Apple hace una revisión ligera del build
3. Una vez aprobado, cualquiera con el enlace puede instalar

---

## Alternativa rápida — Developer ID (sin App Store)

Ideal para compartir con pocas personas sin pasar por TestFlight:

1. Organizer → **Distribute App › Developer ID → Export**
2. Comprime el `.app` en `.zip`
3. Comparte el zip — el usuario abre el `.app` y, si macOS lo bloquea,
   va a **Ajustes › Privacidad y seguridad** → "Abrir igualmente"

---

## Estructura del código

```
PDFtoMarkdown/
└── PDFtoMarkdown/
    ├── PDFtoMarkdownApp.swift   # @main — punto de entrada SwiftUI
    ├── ContentView.swift        # UI drag-and-drop + estados
    └── PDFConverter.swift       # PDFKit → Vision OCR → Markdown
```

**Sin dependencias externas.** Solo frameworks de Apple incluidos en macOS.
