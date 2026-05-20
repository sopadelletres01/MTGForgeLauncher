# Forge Launcher

Auto-updating launcher para Forge en Windows.

Este proyecto permite mantener automáticamente actualizada una instalación de Forge usando los *daily snapshots* oficiales publicados en GitHub.

El launcher:

- Comprueba automáticamente si existe una versión nueva
- Pregunta al usuario si desea actualizar
- Descarga el snapshot más reciente
- Extrae automáticamente la instalación
- Realiza backup de la versión anterior
- Lanza Forge automáticamente

Todo el proceso está pensado para ser lo más automático posible.

---

# Características

- Auto-update de snapshots diarios
- Descarga automática desde GitHub Releases
- Backup automático de la versión anterior
- Instalación segura mediante carpeta staging
- Extracción automática `.tar.bz2`
- Compatible con cualquier snapshot futuro
- No requiere usar Git
- No modifica el registro de Windows

---

# Requisitos

## Windows

Compatible con:

- Windows 10
- Windows 11

---

## 7-Zip (REQUERIDO)

El launcher utiliza `7z.exe` para extraer los snapshots `.tar.bz2`.

Instalar:

https://www.7-zip.org/

Ruta esperada:

```txt
C:\Program Files\7-Zip\7z.exe
```

Si instalas 7-Zip en otra ubicación tendrás que modificar la ruta dentro de:

```txt
updater.ps1
```

Buscar:

```powershell
$sevenZip = "C:\Program Files\7-Zip\7z.exe"
```

---

# Instalación

## Método recomendado

1. Descargar el ZIP del proyecto
2. Extraer la carpeta
3. Instalar 7-Zip
4. Ejecutar:

```txt
ForgeLauncher.bat
```

---

# Estructura del proyecto

```txt
ForgeLauncher/
│
├── Forge/                ← instalación actual de Forge
├── backup/               ← backup automático
├── temp/                 ← archivos temporales
├── staging/              ← instalación temporal segura
│
├── launcher.ps1          ← launcher principal
├── updater.ps1           ← sistema de actualización
├── version.txt           ← versión instalada
├── ForgeLauncher.bat     ← launcher recomendado
│
└── README.md
```

---

# Cómo funciona

## Launcher

`launcher.ps1`:

1. Lee la versión instalada
2. Consulta la última versión online
3. Pregunta al usuario si quiere actualizar
4. Ejecuta el updater
5. Lanza Forge

---

## Updater

`updater.ps1`:

1. Descarga el último snapshot `.tar.bz2`
2. Extrae `.bz2 → .tar`
3. Extrae `.tar → staging`
4. Verifica que `forge.exe` existe
5. Hace backup de la instalación anterior
6. Reemplaza la instalación actual
7. Limpia archivos temporales

---

# Seguridad

El updater:

- Nunca reemplaza Forge antes de validar la nueva instalación
- Mantiene backup automático
- Usa carpeta staging para evitar instalaciones corruptas
- Limpia archivos temporales automáticamente

---

# Notas importantes

## No ejecutar Forge mientras se actualiza

El updater puede fallar si Forge está abierto durante la actualización.

---

## PowerShell

El launcher usa PowerShell internamente.

El archivo `.bat` ya incluye:

```txt
-ExecutionPolicy Bypass
```

por lo que normalmente NO es necesario modificar configuraciones del sistema.

---

# Problemas conocidos

## Descargas lentas

GitHub Releases puede ser lento dependiendo de la región o el tráfico.

---

## Antivirus

Algunos antivirus pueden ralentizar:

- descargas grandes
- extracción de archivos
- scripts PowerShell

---

# Futuras mejoras

Posibles mejoras futuras:

- Launcher gráfico
- Barra de progreso
- EXE standalone
- Auto-update del launcher
- Verificación SHA256
- Rollback automático avanzado

---

# Créditos

Forge:

https://github.com/Card-Forge/forge

7-Zip:

https://www.7-zip.org/
