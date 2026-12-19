/*
 * Rutiva - Aplicacion de escritorio (Electron)
 * -------------------------------------------------
 * Abre una ventana propia (sin navegador), arranca el backend
 * automaticamente y lo apaga al cerrar la ventana.
 *
 * La carpeta del proyecto se detecta sola (ver findProject): no hay
 * ninguna ruta escrita a mano en este archivo.
 */
const { app, BrowserWindow, Menu, shell, session } = require('electron');
const { spawn } = require('child_process');
const path = require('path');
const http = require('http');
const fs = require('fs');

const PORT = 8000;
const ORIGIN = `http://127.0.0.1:${PORT}`;
/**
 * Bind only on localhost by default: the panel and the API carry session tokens
 * over plain HTTP, so exposing them to the whole office WiFi is opt-in.
 * To use the phone on the same network run "PREPARAR CELULAR.bat" (sets
 * RUTASCAN_BIND=0.0.0.0) or set it by hand.
 */
const BIND = process.env.RUTASCAN_BIND || '127.0.0.1';
/** The React panel is served under /app by the Rutiva backend (the root is the public landing). */
const HOME = `${ORIGIN}/app/`;

/**
 * Localiza la carpeta del proyecto Rutiva (la que contiene `backend/` y `.venv/`).
 *
 * Orden de busqueda:
 *   1. variable de entorno RUTASCAN_PROJECT
 *   2. %LOCALAPPDATA%\RutaScan\project.txt  (lo escribe tools/instalar_escritorio.ps1)
 *   3. carpetas superiores a la app (modo desarrollo o dist/ dentro del proyecto)
 *   4. carpeta de trabajo actual
 */
function findProject() {
  const candidates = [];
  if (process.env.RUTASCAN_PROJECT) candidates.push(process.env.RUTASCAN_PROJECT);
  try {
    const cfg = path.join(
      process.env.LOCALAPPDATA || process.env.HOME || '',
      'RutaScan',
      'project.txt'
    );
    const saved = fs.readFileSync(cfg, 'utf8').trim();
    if (saved) candidates.push(saved);
  } catch (e) {}
  let dir = __dirname;
  for (let i = 0; i < 6; i += 1) {
    candidates.push(dir);
    dir = path.dirname(dir);
  }
  candidates.push(process.cwd());
  for (const c of candidates) {
    try {
      if (c && fs.existsSync(path.join(c, 'backend', 'app', 'main.py'))) return c;
    } catch (e) {}
  }
  return candidates[0] || process.cwd();
}

const PROJECT = findProject();
const PYTHON = path.join(PROJECT, '.venv', 'Scripts', 'python.exe');

let server = null;
let win = null;

const LOADING = `<!doctype html><html><head><meta charset="utf-8"><style>
html,body{height:100%;margin:0}
body{display:flex;align-items:center;justify-content:center;background:#09090b;color:#f4f4f5;font-family:'Segoe UI',system-ui,sans-serif}
.box{text-align:center}
.logo{font-size:48px;font-weight:800;letter-spacing:-1px}
.logo span{color:#ef4444}
.sub{margin-top:12px;color:#a1a1aa;font-size:14px}
.spin{margin:28px auto 0;width:40px;height:40px;border:4px solid #27272a;border-top-color:#dc2626;border-radius:50%;animation:s 1s linear infinite}
@keyframes s{to{transform:rotate(360deg)}}
</style></head><body><div class="box">
<div class="logo">Ruta<span>Scan</span></div>
<div class="sub">Iniciando el sistema...</div>
<div class="spin"></div>
</div></body></html>`;

const MISSING = `<!doctype html><html><head><meta charset="utf-8"><style>
html,body{height:100%;margin:0}
body{display:flex;align-items:center;justify-content:center;background:#09090b;color:#f4f4f5;font-family:'Segoe UI',system-ui,sans-serif}
.box{max-width:640px;padding:32px;line-height:1.55}
h1{font-size:22px;margin:0 0 6px}
h1 span{color:#ef4444}
p{color:#d4d4d8;font-size:14px}
code{background:#27272a;padding:2px 6px;border-radius:6px;font-size:13px}
ul{color:#d4d4d8;font-size:14px}
</style></head><body><div class="box">
<h1>Ruta<span>Scan</span> - no encontre el proyecto</h1>
<p>La aplicacion necesita la carpeta del proyecto (la que tiene <code>backend</code> y <code>.venv</code>).</p>
<ul>
  <li>Ejecute <code>INSTALAR Rutiva.bat</code> desde la carpeta del proyecto y vuelva a abrir la app.</li>
  <li>O indique la carpeta a mano: variable de entorno <code>RUTASCAN_PROJECT</code>.</li>
</ul>
<p>Buscado en:<br><code>${PROJECT}</code></p>
</div></body></html>`;

function healthCheck(cb) {
  const req = http.get(
    { host: '127.0.0.1', port: PORT, path: '/health', timeout: 1500 },
    (res) => {
      res.resume();
      cb(res.statusCode === 200);
    }
  );
  req.on('error', () => cb(false));
  req.on('timeout', () => {
    req.destroy();
    cb(false);
  });
}

function startServer() {
  const backend = path.join(PROJECT, 'backend');
  server = spawn(
    PYTHON,
    ['-m', 'uvicorn', 'app.main:app', '--host', BIND, '--port', String(PORT)],
    {
      cwd: backend,
      env: Object.assign({}, process.env, {
        DATABASE_URL: 'sqlite+pysqlite:///./rutascan_demo.db',
        SEED_DEMO_DATA: 'true',
        WEB_DIR: path.join(PROJECT, 'web'),
        PYTHONPATH: backend,
      }),
      windowsHide: true,
      detached: false,
      stdio: 'ignore',
    }
  );
  server.on('error', () => {});
}

function createWindow() {
  win = new BrowserWindow({
    width: 1440,
    height: 900,
    minWidth: 1024,
    minHeight: 700,
    backgroundColor: '#09090b',
    title: 'Rutiva',
    autoHideMenuBar: true,
    icon: path.join(__dirname, 'build', 'icon.png'),
  });
  win.setMenuBarVisibility(false);
  win.loadURL('data:text/html;charset=utf-8,' + encodeURIComponent(LOADING));
  win.on('closed', () => {
    win = null;
  });
  win.webContents.setWindowOpenHandler(({ url }) => {
    // Internal links (panel sections) stay inside the window.
    if (url.startsWith(ORIGIN)) {
      win.loadURL(url);
      return { action: 'deny' };
    }
    // Generated binaries (QR labels) open in a small viewer window.
    if (url.startsWith('blob:') || url.startsWith('data:')) {
      const viewer = new BrowserWindow({
        width: 460,
        height: 560,
        parent: win,
        autoHideMenuBar: true,
        title: 'Rutiva - Etiqueta QR',
      });
      viewer.setMenuBarVisibility(false);
      viewer.loadURL(url);
      return { action: 'deny' };
    }
    // Anything else (maps, docs) opens in the default browser.
    shell.openExternal(url);
    return { action: 'deny' };
  });
}

function poll(tries) {
  healthCheck((ok) => {
    if (ok || tries <= 0) {
      if (win) win.loadURL(HOME);
      return;
    }
    setTimeout(() => poll(tries - 1), 500);
  });
}

function shutdown() {
  if (server && server.pid) {
    try {
      spawn('taskkill', ['/pid', String(server.pid), '/t', '/f'], {
        windowsHide: true,
      });
    } catch (e) {}
    server = null;
  }
}

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (win) {
      if (win.isMinimized()) win.restore();
      win.focus();
    }
  });

  app.whenReady().then(async () => {
    if (process.platform === 'win32') app.setAppUserModelId('Rutiva');
    Menu.setApplicationMenu(null);
    // El panel se actualiza con cada build: limpia la cache HTTP para no
    // seguir cargando el index.html/assets viejos guardados por Electron.
    await session.defaultSession.clearCache().catch(() => {});
    healthCheck((ok) => {
      if (!ok) startServer();
      createWindow();
      // Sin entorno de Python no hay backend: mostrar la ayuda y no insistir.
      if (!ok && !fs.existsSync(PYTHON)) {
        if (win) {
          win.loadURL('data:text/html;charset=utf-8,' + encodeURIComponent(MISSING));
        }
        return;
      }
      poll(150);
    });
  });

  app.on('window-all-closed', () => {
    shutdown();
    app.quit();
  });
  app.on('before-quit', shutdown);
}
