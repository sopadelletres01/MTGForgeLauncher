# Forge Launcher

Auto-updating launcher para Forge en Windows.

Este proyecto permite mantener automáticamente actualizada una instalación de Forge usando los *daily snapshots* oficiales publicados en GitHub.

Solo tienes que hacer doble clic en `ForgeLauncher.bat`. El launcher:

- Instala Forge la primera vez
- Comprueba si hay una versión nueva y, si la hay, pregunta si quieres actualizar
- Si ya tienes la última versión, abre Forge directamente sin preguntar nada
- Guarda la versión anterior por si la nueva da problemas
- Abre Forge

---

# Características

- Auto-update de snapshots diarios
- Descarga directa desde GitHub Releases (sin usar la API de GitHub, así que no hay límite de peticiones)
- Backup automático de la versión anterior y restauración con un doble clic
- Instalación segura mediante carpeta staging
- Si la actualización falla, sigues teniendo la versión anterior
- Funciona sin conexión: si no puede comprobar actualizaciones, abre la versión instalada
- Avisa si falta Java o si es demasiado antiguo
- No requiere usar Git
- No modifica el registro de Windows

---

# Requisitos

## Windows

Compatible con:

- Windows 10
- Windows 11

---

## Java 17 o superior (REQUERIDO)

Forge no incluye Java. Si no lo tienes, descarga e instala Temurin (Java 17 o superior):

https://adoptium.net/temurin/releases/

El launcher avisa al abrir Forge si no encuentra Java o si la versión es demasiado antigua.

---

## 7-Zip (REQUERIDO)

El launcher utiliza `7z.exe` para extraer los snapshots `.tar.bz2`.

Instalar:

https://www.7-zip.org/

Se busca automáticamente en:

```txt
C:\Program Files\7-Zip\7z.exe
C:\Program Files (x86)\7-Zip\7z.exe
```

o en cualquier carpeta del `PATH`.

---

# Instalación

1. Descargar el ZIP del proyecto
2. Extraer la carpeta
3. Instalar Java y 7-Zip
4. Hacer doble clic en `ForgeLauncher.bat`

La primera vez descargará e instalará Forge. A partir de ahí, usa siempre `ForgeLauncher.bat` para abrir Forge.

---

# Uso

## Abrir Forge

Doble clic en `ForgeLauncher.bat`.

- Si estás al día, Forge se abre directamente.
- Si hay una versión nueva, te pregunta `Actualizar? (S/N)`.
- Si todo va bien, la ventana se cierra sola. Si algo falla, se queda abierta para que puedas leer el error.

## Volver a la versión anterior

Los snapshots diarios a veces traen fallos. Si la versión nueva no te funciona, haz doble clic en `RestaurarVersionAnterior.bat`.

- Intercambia la versión instalada con la guardada en `backup/` y abre Forge.
- Si lo vuelves a ejecutar, vuelves a la otra versión.
- Mientras uses la versión anterior, `ForgeLauncher.bat` te seguirá ofreciendo actualizar. Responde `N` hasta que salga un snapshot que funcione.

## Reinstalar Forge desde cero

Borra la carpeta `Forge/` y haz doble clic en `ForgeLauncher.bat`.

---

# Estructura del proyecto

```txt
ForgeLauncher/
│
├── Forge/                         ← instalación actual de Forge
├── backup/                        ← versión anterior (para restaurarla)
├── temp/                          ← archivos temporales
├── staging/                       ← instalación temporal segura
│
├── ForgeLauncher.bat              ← abre Forge (lo que tienes que usar)
├── RestaurarVersionAnterior.bat   ← vuelve a la versión anterior
├── launcher.ps1                   ← launcher principal
├── updater.ps1                    ← sistema de actualización
├── rollback.ps1                   ← restauración de la versión anterior
├── version.txt                    ← versión instalada (se genera solo)
├── backup_version.txt             ← versión guardada en backup/ (se genera solo)
│
└── README.md
```

---

# Cómo funciona

## Launcher

`launcher.ps1`:

1. Lee la versión instalada
2. Consulta la última versión online
3. Si hay una nueva, pregunta si quieres actualizar y ejecuta el updater
4. Comprueba que hay Java 17 o superior
5. Lanza Forge

---

## Updater

`updater.ps1`:

1. Descarga el snapshot `.tar.bz2`
2. Extrae `.bz2 → .tar`
3. Extrae `.tar → staging`
4. Verifica que `forge.exe` existe
5. Mueve la instalación actual a `backup/`
6. Coloca la nueva versión en `Forge/` (si falla, restaura la anterior)
7. Guarda `version.txt` y `backup_version.txt`
8. Limpia archivos temporales

---

# Seguridad

El updater:

- Nunca reemplaza Forge antes de validar la nueva instalación
- Mantiene backup automático
- Usa carpeta staging para evitar instalaciones corruptas
- Si algo falla a mitad, deja la versión anterior en su sitio
- Limpia archivos temporales automáticamente

---

# Notas importantes

## Cierra Forge antes de actualizar

Si Forge está abierto, la actualización no se aplica y el launcher te pide que lo cierres. Tu versión actual no se toca.

---

## PowerShell

El launcher usa PowerShell internamente.

Los archivos `.bat` ya incluyen:

```txt
-ExecutionPolicy Bypass
```

por lo que normalmente NO es necesario modificar configuraciones del sistema.

---

## Instalar Forge en otra carpeta

Por defecto Forge se instala en `Forge/`, dentro de esta carpeta. Para usar otra ruta, define la variable de entorno `FORGE_DIR`. En ese caso `backup/` y `staging/` se crean junto a esa carpeta.

---

# Problemas conocidos

## Descargas lentas

GitHub Releases puede ser lento dependiendo de la región o el tráfico.

---

## "Fallo al descargar" justo después de un snapshot nuevo

Durante unos minutos tras publicarse un snapshot, el archivo puede no estar disponible todavía. Espera un poco y vuelve a intentarlo.

---

## Antivirus

Algunos antivirus pueden ralentizar:

- descargas grandes
- extracción de archivos
- scripts PowerShell

---

# Créditos

Forge:

[https://github.com/Card-Forge/forge](https://github.com/Card-Forge/forge)

7-Zip:

https://www.7-zip.org/
