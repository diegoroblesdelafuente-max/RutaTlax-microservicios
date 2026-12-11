"use strict";

let sesion = null;
let tipos = [];

const $ = (s, el = document) => el.querySelector(s);
const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const dinero = (n) => (Number(n) < 0 ? "-$" : "$") + Math.abs(Number(n || 0)).toLocaleString("es-MX", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const hora = (h) => String(h || "").slice(0, 5);
const fechaLarga = (f) => {
  if (!f) return "";
  const [a, m, d] = String(f).slice(0, 10).split("-").map(Number);
  return new Date(a, m - 1, d).toLocaleDateString("es-MX", { weekday: "short", day: "numeric", month: "short" });
};
const estado = (e) => `<span class="estado ${esc(e)}">${esc(e)}</span>`;

function guardarSesion(s) {
  sesion = s;
  try { s ? sessionStorage.setItem("rutatlax", JSON.stringify(s)) : sessionStorage.removeItem("rutatlax"); } catch (e) { }
}
function leerSesion() {
  try { return JSON.parse(sessionStorage.getItem("rutatlax")); } catch (e) { return null; }
}

async function api(metodo, ruta, cuerpo) {
  const op = { method: metodo, headers: {} };
  if (sesion) op.headers.Authorization = "Bearer " + sesion.token;
  if (cuerpo !== undefined) {
    op.headers["Content-Type"] = "application/json";
    op.body = JSON.stringify(cuerpo);
  }
  let r;
  try {
    r = await fetch("/api/" + ruta, op);
  } catch (e) {
    throw new Error("No hay conexion con el API Gateway");
  }
  let datos = null;
  try { datos = await r.json(); } catch (e) { }
  if (!r.ok) {
    if (r.status === 401 && sesion && !ruta.startsWith("auth/login")) {
      salir();
      aviso((datos && datos.error) || "Sesion expirada", "mal");
    }
    const err = new Error((datos && datos.error) || "Error " + r.status);
    err.estado = r.status;
    throw err;
  }
  return datos;
}

function aviso(texto, tipo = "") {
  const a = $("#aviso");
  a.textContent = texto;
  a.className = "aviso " + tipo;
  clearTimeout(aviso.t);
  aviso.t = setTimeout(() => a.classList.add("oculto"), 4500);
}

function modal(html) {
  $("#modal-cuerpo").innerHTML = html;
  $("#modal").classList.remove("oculto");
}
function cerrarModal() { $("#modal").classList.add("oculto"); }

/* ---------- estado de microservicios ---------- */

let ultimoEstado = [];
async function cargarEstado() {
  try {
    const r = await fetch("/api/estado");
    ultimoEstado = await r.json();
  } catch (e) {
    ultimoEstado = [];
  }
  const html = ultimoEstado.map((s) => {
    const l = String(s.lenguaje).startsWith("Java") ? "Java" : "Python";
    return `<span class="serv" title="${esc(s.lenguaje)} · puerto ${s.puerto}"><span class="punto ${s.activo ? "on" : ""}"></span>${esc(s.servicio)} <span class="leng ${l}">${l}</span></span>`;
  }).join("");
  $("#tira-servicios").innerHTML = html;
  $("#login-servicios").innerHTML = html;
  return ultimoEstado;
}

/* ---------- login ---------- */

$("#form-login").addEventListener("submit", async (ev) => {
  ev.preventDefault();
  const f = new FormData(ev.target);
  $("#login-error").textContent = "";
  try {
    const r = await api("POST", "auth/login", { usuario: f.get("usuario"), contrasena: f.get("contrasena") });
    guardarSesion({ token: r.token, usuario: r.usuario, rol: r.rol });
    ev.target.reset();
    entrar();
  } catch (e) {
    $("#login-error").textContent = e.message;
  }
});

$("#salir").addEventListener("click", () => salir());
$("#modal-cerrar").addEventListener("click", cerrarModal);
$("#modal").addEventListener("click", (e) => { if (e.target.id === "modal") cerrarModal(); });

function salir() {
  guardarSesion(null);
  $("#pantalla-app").classList.add("oculto");
  $("#pantalla-login").classList.remove("oculto");
  cargarEstado();
}

const TODOS = ["admin", "gerente", "taquilla", "logistica"];
const VISTAS = {
  vender: { titulo: "Vender boletos", roles: ["taquilla", "admin"], fn: vistaVender },
  reservas: { titulo: "Reservas y cobros", roles: ["taquilla", "gerente", "admin"], fn: vistaReservas },
  corridas: { titulo: "Corridas", roles: TODOS, fn: vistaCorridas },
  reportes: { titulo: "Reportes", roles: ["gerente", "admin"], fn: vistaReportes },
  arquitectura: { titulo: "Microservicios y permisos", roles: TODOS, fn: vistaArquitectura },
};

function entrar() {
  $("#pantalla-login").classList.add("oculto");
  $("#pantalla-app").classList.remove("oculto");
  $("#u-nombre").textContent = sesion.usuario;
  $("#u-rol").textContent = sesion.rol;
  const menu = $("#menu");
  menu.innerHTML = "";
  const disponibles = Object.entries(VISTAS).filter(([, v]) => v.roles.includes(sesion.rol));
  for (const [clave, v] of disponibles) {
    const b = document.createElement("button");
    b.textContent = v.titulo;
    b.dataset.vista = clave;
    b.onclick = () => abrir(clave);
    menu.appendChild(b);
  }
  cargarEstado();
  abrir(disponibles[0][0]);
}

function abrir(clave) {
  document.querySelectorAll("#menu button").forEach((b) => b.classList.toggle("activo", b.dataset.vista === clave));
  $("#contenido").innerHTML = `<div class="vacio">Cargando…</div>`;
  VISTAS[clave].fn($("#contenido")).catch((e) => {
    $("#contenido").innerHTML = `<div class="tarjeta"><b>No se pudo cargar:</b> ${esc(e.message)}</div>`;
  });
}

/* ---------- vender ---------- */

let venta;
function nuevaVenta() {
  venta = { paso: 1, filtros: { origen: "", destino: "", fecha: "" }, corrida: null, asientos: new Map(), cliente: null, reserva: null, pago: null };
}
nuevaVenta();

async function vistaVender(el) {
  if (!tipos.length) tipos = await api("GET", "ventas/tipos");
  const nombres = ["Corrida", "Asientos", "Cliente", "Pago", "Boletos"];
  const pasos = nombres.map((n, i) => `<div class="paso ${venta.paso === i + 1 ? "activo" : venta.paso > i + 1 ? "hecho" : ""}">Paso ${i + 1}<b>${n}</b></div>`).join("");
  el.innerHTML = `<h2>Vender boletos</h2><div class="pasos">${pasos}</div><div id="paso"></div>`;
  const p = $("#paso", el);
  if (venta.paso === 1) return pasoCorrida(p);
  if (venta.paso === 2) return pasoAsientos(p);
  if (venta.paso === 3) return pasoCliente(p);
  if (venta.paso === 4) return pasoPago(p);
  return pasoBoletos(p);
}
const irPaso = (n) => { venta.paso = n; abrir("vender"); };

async function pasoCorrida(el) {
  const ciudades = await api("GET", "catalogo/ciudades");
  const opc = (sel) => `<option value="">Todas</option>` + ciudades.map((c) => `<option ${c.nombre === sel ? "selected" : ""}>${esc(c.nombre)}</option>`).join("");
  const f = venta.filtros;
  el.innerHTML = `
    <div class="tarjeta"><div class="fila">
      <label>Origen<select id="f-origen">${opc(f.origen)}</select></label>
      <label>Destino<select id="f-destino">${opc(f.destino)}</select></label>
      <label>Fecha<input type="date" id="f-fecha" value="${esc(f.fecha)}"></label>
      <button class="btn primario" id="buscar">Buscar</button>
    </div></div>
    <div id="lista" class="corridas"></div>`;
  const buscar = async () => {
    f.origen = $("#f-origen").value; f.destino = $("#f-destino").value; f.fecha = $("#f-fecha").value;
    const qs = new URLSearchParams(f).toString();
    const lista = await api("GET", "catalogo/corridas?" + qs);
    $("#lista").innerHTML = lista.length ? lista.map((c) => `
      <div class="corrida" data-id="${c.id_corrida}">
        <div class="hora">${hora(c.hora_salida)}<small>${fechaLarga(c.fecha)}</small></div>
        <div><b>${esc(c.ciudad_origen)} → ${esc(c.ciudad_destino)}</b><br>
          <span class="etiqueta">${esc(c.clase)}</span><span class="etiqueta">Llega ${hora(c.hora_llegada)}</span><span class="etiqueta">Corrida #${c.id_corrida}</span></div>
        <div><b>${c.lugares_libres}</b> <small>lugares</small></div>
        <div class="precio">${dinero(c.precio_base)}</div>
      </div>`).join("") : `<div class="vacio">No hay corridas a la venta con esos filtros.</div>`;
    document.querySelectorAll(".corrida").forEach((d) => d.onclick = async () => {
      venta.corrida = await api("GET", "catalogo/corridas/" + d.dataset.id);
      venta.asientos = new Map();
      irPaso(2);
    });
  };
  $("#buscar").onclick = () => buscar().catch((e) => aviso(e.message, "mal"));
  await buscar();
}

function precioTipo(idTipo) {
  const p = venta.corrida.precios.find((x) => x.id_tipo === Number(idTipo));
  return p ? p.precio : 0;
}

async function pasoAsientos(el) {
  const c = venta.corrida;
  const ocupados = new Set(c.asientos_ocupados);
  let celdas = "";
  for (let n = 1; n <= c.capacidad; n++) {
    if ((n - 1) % 4 === 2) celdas += `<div class="pasillo"></div>`;
    const cls = ocupados.has(n) ? "ocupado" : venta.asientos.has(n) ? "elegido" : "";
    celdas += `<button class="asiento ${cls}" data-n="${n}" ${ocupados.has(n) ? "disabled" : ""}>${n}</button>`;
  }
  el.innerHTML = `
    <div class="rejilla2">
      <div class="tarjeta">
        <h3>${esc(c.ciudad_origen)} → ${esc(c.ciudad_destino)} · ${fechaLarga(c.fecha)} ${hora(c.hora_salida)}</h3>
        <p><small>${esc(c.terminal_origen)} → ${esc(c.terminal_destino)} · Autobús ${esc(c.placa)} (${esc(c.clase)}) · Conductor: ${esc(c.conductor)}</small></p>
        <div class="autobus"><div class="frente">▲ Frente / conductor</div><div class="asientos">${celdas}</div></div>
        <div class="leyenda"><span><i></i>Libre</span><span><i style="background:var(--guinda)"></i>Elegido</span><span><i style="background:#d9d4cc"></i>Ocupado</span></div>
      </div>
      <div class="tarjeta">
        <h3>Pasajeros</h3>
        <div id="pasajeros"></div>
        <div class="total"><span>Total</span><span id="total"></span></div>
        <div class="acciones">
          <button class="btn" id="atras">← Corridas</button>
          <button class="btn primario" id="seguir" style="flex:1">Continuar</button>
        </div>
      </div>
    </div>`;
  const pintar = () => {
    const ops = (sel) => tipos.map((t) => `<option value="${t.id_tipo}" ${t.id_tipo === Number(sel) ? "selected" : ""}>${esc(t.nombre)} (${dinero(precioTipo(t.id_tipo))})</option>`).join("");
    const lista = [...venta.asientos.entries()].sort((a, b) => a[0] - b[0]);
    $("#pasajeros").innerHTML = lista.length ? lista.map(([n, p]) => `
      <div class="pasajero"><div class="cab"><span>Asiento ${n}</span><span>${dinero(precioTipo(p.id_tipo))}</span></div>
        <div class="fila"><input data-n="${n}" data-campo="nombre" placeholder="Nombre completo del pasajero" value="${esc(p.nombre)}">
        <select data-n="${n}" data-campo="id_tipo" style="max-width:170px">${ops(p.id_tipo)}</select></div></div>`).join("")
      : `<div class="vacio">Elige uno o más asientos en el mapa (máximo 10).</div>`;
    const total = lista.reduce((s, [, p]) => s + precioTipo(p.id_tipo), 0);
    $("#total").textContent = dinero(total);
    $("#seguir").disabled = !lista.length;
    document.querySelectorAll("#pasajeros [data-campo]").forEach((i) => {
      i.oninput = i.onchange = () => {
        venta.asientos.get(Number(i.dataset.n))[i.dataset.campo] = i.value;
        if (i.dataset.campo === "id_tipo") pintar();
      };
    });
  };
  document.querySelectorAll(".asiento:not(.ocupado)").forEach((b) => b.onclick = () => {
    const n = Number(b.dataset.n);
    if (venta.asientos.has(n)) { venta.asientos.delete(n); b.classList.remove("elegido"); }
    else {
      if (venta.asientos.size >= 10) return aviso("Máximo 10 boletos por compra", "mal");
      venta.asientos.set(n, { nombre: "", id_tipo: 1 });
      b.classList.add("elegido");
    }
    pintar();
  });
  $("#atras").onclick = () => irPaso(1);
  $("#seguir").onclick = () => {
    const falta = [...venta.asientos.entries()].find(([, p]) => p.nombre.trim().length < 3);
    if (falta) return aviso(`Escribe el nombre del pasajero del asiento ${falta[0]}`, "mal");
    irPaso(3);
  };
  pintar();
}

async function pasoCliente(el) {
  const total = [...venta.asientos.values()].reduce((s, p) => s + precioTipo(p.id_tipo), 0);
  el.innerHTML = `
    <div class="rejilla2">
      <div class="tarjeta">
        <h3>¿Quién compra?</h3>
        <div class="fila"><input id="q" placeholder="Buscar cliente por nombre, correo o teléfono"><button class="btn" id="nuevo">+ Cliente nuevo</button></div>
        <div class="lista-clientes" id="clientes"></div>
        <form id="form-cliente" class="oculto tarjeta">
          <h3>Registrar cliente</h3>
          <div class="fila"><label>Nombre<input name="nombre" required></label><label>Apellidos<input name="apellidos" required></label></div>
          <div class="fila"><label>Correo<input name="correo" type="email"></label><label>Teléfono (10 dígitos)<input name="telefono"></label></div>
          <button class="btn primario">Guardar cliente</button>
        </form>
      </div>
      <div class="tarjeta">
        <h3>Resumen</h3>
        <p><b>${esc(venta.corrida.ciudad_origen)} → ${esc(venta.corrida.ciudad_destino)}</b><br><small>${fechaLarga(venta.corrida.fecha)} · ${hora(venta.corrida.hora_salida)} · Corrida #${venta.corrida.id_corrida}</small></p>
        <p>Asientos: <b>${[...venta.asientos.keys()].sort((a, b) => a - b).join(", ")}</b></p>
        <p>Cliente: <b id="cli-sel">${venta.cliente ? esc(venta.cliente.nombre + " " + venta.cliente.apellidos) : "—"}</b></p>
        <div class="total"><span>Total</span><span>${dinero(total)}</span></div>
        <div class="acciones"><button class="btn" id="atras">← Asientos</button><button class="btn primario" id="comprar" style="flex:1" ${venta.cliente ? "" : "disabled"}>Apartar boletos</button></div>
        <p class="nota">La compra se hace en una sola transacción: si un asiento ya se ocupó, no se guarda nada.</p>
      </div>
    </div>`;
  const elegir = (c) => {
    venta.cliente = c;
    $("#cli-sel").textContent = c.nombre + " " + c.apellidos;
    $("#comprar").disabled = false;
    document.querySelectorAll("#clientes div").forEach((d) => d.classList.toggle("sel", Number(d.dataset.id) === c.id_cliente));
  };
  const buscar = async () => {
    const lista = await api("GET", "ventas/clientes?q=" + encodeURIComponent($("#q").value));
    $("#clientes").innerHTML = lista.map((c) => `<div data-id="${c.id_cliente}" class="${venta.cliente && venta.cliente.id_cliente === c.id_cliente ? "sel" : ""}"><b>${esc(c.nombre)} ${esc(c.apellidos)}</b><br><small>${esc(c.correo || "sin correo")} · ${esc(c.telefono || "sin teléfono")}</small></div>`).join("") || `<div class="vacio">Sin resultados</div>`;
    document.querySelectorAll("#clientes div[data-id]").forEach((d) => d.onclick = () => elegir(lista.find((c) => c.id_cliente === Number(d.dataset.id))));
  };
  let t;
  $("#q").oninput = () => { clearTimeout(t); t = setTimeout(() => buscar().catch((e) => aviso(e.message, "mal")), 250); };
  $("#nuevo").onclick = () => $("#form-cliente").classList.toggle("oculto");
  $("#form-cliente").onsubmit = async (ev) => {
    ev.preventDefault();
    const datos = Object.fromEntries(new FormData(ev.target));
    try {
      const c = await api("POST", "ventas/clientes", datos);
      aviso("Cliente registrado", "bien");
      ev.target.reset();
      ev.target.classList.add("oculto");
      $("#q").value = c.nombre + " " + c.apellidos;
      await buscar();
      elegir(c);
    } catch (e) { aviso(e.message, "mal"); }
  };
  $("#atras").onclick = () => irPaso(2);
  $("#comprar").onclick = async () => {
    $("#comprar").disabled = true;
    try {
      const pasajeros = [...venta.asientos.entries()].map(([n, p]) => ({ asiento: n, nombre: p.nombre.trim(), id_tipo: Number(p.id_tipo) }));
      venta.reserva = await api("POST", "ventas/comprar", { id_cliente: venta.cliente.id_cliente, id_corrida: venta.corrida.id_corrida, pasajeros });
      aviso(`Reserva ${venta.reserva.folio} apartada`, "bien");
      irPaso(4);
    } catch (e) {
      $("#comprar").disabled = false;
      aviso(e.message, "mal");
      if (e.estado === 409) {
        venta.corrida = await api("GET", "catalogo/corridas/" + venta.corrida.id_corrida);
      }
    }
  };
  await buscar();
}

function formPago(reserva, alTerminar) {
  const id = "pago" + reserva.folio;
  const html = `
    <form id="${id}">
      <div class="fila">
        <label>Método<select name="metodo"><option>Efectivo</option><option>Tarjeta</option><option>Transferencia</option></select></label>
        <label>Monto a pagar<input name="monto" type="number" step="0.01" min="0.01" value="${Number(reserva.saldo).toFixed(2)}"></label>
        <label class="efectivo">Efectivo recibido<input name="recibido" type="number" step="0.01" placeholder="opcional"></label>
      </div>
      <button class="btn primario">Cobrar</button>
      <p class="nota">Tarjeta y transferencia se simulan: el servicio de pagos genera una referencia de autorización.</p>
    </form>`;
  setTimeout(() => {
    const f = document.getElementById(id);
    if (!f) return;
    f.metodo.onchange = () => f.querySelector(".efectivo").classList.toggle("oculto", f.metodo.value !== "Efectivo");
    f.onsubmit = async (ev) => {
      ev.preventDefault();
      const cuerpo = { folio: reserva.folio, metodo: f.metodo.value, monto: Number(f.monto.value) };
      if (f.metodo.value === "Efectivo" && f.recibido.value) cuerpo.recibido = Number(f.recibido.value);
      f.querySelector("button").disabled = true;
      try {
        const r = await api("POST", "pagos/pagos", cuerpo);
        let msg = `Pago registrado. Saldo: ${dinero(r.saldo)}`;
        if (r.referencia) msg += ` · Ref. ${r.referencia}`;
        if (r.cambio) msg += ` · Cambio: ${dinero(r.cambio)}`;
        aviso(msg, "bien");
        alTerminar(r);
      } catch (e) {
        f.querySelector("button").disabled = false;
        aviso(e.message, "mal");
      }
    };
  });
  return html;
}

async function pasoPago(el) {
  const r = venta.reserva;
  el.innerHTML = `
    <div class="rejilla2">
      <div class="tarjeta">
        <h3>Reserva ${r.folio} · ${esc(r.cliente)}</h3>
        <table><tr><th>Asiento</th><th>Pasajero</th><th>Tipo</th><th class="num">Precio</th></tr>
        ${r.detalle_boletos.map((b) => `<tr><td>${b.num_asiento}</td><td>${esc(b.nombre_pasajero)}</td><td>${esc(b.tipo_pasajero)}</td><td class="num">${dinero(b.precio_final)}</td></tr>`).join("")}</table>
        <div class="total"><span>Total</span><span>${dinero(r.total)}</span></div>
        <p>Pagado: <b>${dinero(r.pagado)}</b> · Saldo: <b>${dinero(r.saldo)}</b> · ${estado(r.estado)}</p>
      </div>
      <div class="tarjeta">
        <h3>Cobrar</h3>
        <div id="zona-pago"></div>
        <div class="acciones"><button class="btn" id="despues">Cobrar después</button><button class="btn peligro" id="cancelar">Cancelar reserva</button></div>
      </div>
    </div>`;
  $("#zona-pago").innerHTML = formPago(r, async (pago) => {
    venta.reserva = await api("GET", "ventas/reservas/" + r.folio);
    venta.pago = pago;
    irPaso(venta.reserva.saldo <= 0 ? 5 : 4);
  });
  $("#despues").onclick = () => { aviso(`La reserva ${r.folio} quedó Pendiente; puedes cobrarla en "Reservas y cobros"`); irPaso(5); };
  $("#cancelar").onclick = async () => {
    if (!confirm(`¿Cancelar la reserva ${r.folio}? Se liberan los asientos.`)) return;
    try {
      await api("POST", `ventas/reservas/${r.folio}/cancelar`);
      aviso("Reserva cancelada", "bien");
      nuevaVenta();
      abrir("vender");
    } catch (e) { aviso(e.message, "mal"); }
  };
}

function htmlBoletos(r) {
  return `<div id="imprimible">${r.detalle_boletos.filter((b) => b.estado !== "Cancelado").map((b) => `
    <div class="boleto">
      <div class="izq">
        <div class="ruta">${esc(b.nombre_ruta)}</div>
        <div>${fechaLarga(b.fecha)} · Sale ${hora(b.hora_salida)} · Llega ${hora(b.hora_llegada)}</div>
        <div style="margin-top:8px"><b>${esc(b.nombre_pasajero)}</b> · ${esc(b.tipo_pasajero)}</div>
        <small>Folio ${b.folio} · Boleto ${b.id_boleto} · Autobús ${esc(b.placa)} (${esc(b.clase)}) · ${dinero(b.precio_final)} · ${estado(b.estado)}</small>
      </div>
      <div class="der"><small style="color:#f1d9e0">ASIENTO</small><b>${b.num_asiento}</b><small style="color:#f1d9e0">RutaTlax</small></div>
    </div>`).join("")}</div>`;
}

async function pasoBoletos(el) {
  const r = await api("GET", "ventas/reservas/" + venta.reserva.folio);
  el.innerHTML = `
    <div class="tarjeta">
      <h3>Reserva ${r.folio} · ${esc(r.cliente)} ${estado(r.estado)}</h3>
      <p>Total ${dinero(r.total)} · Pagado ${dinero(r.pagado)} · Saldo ${dinero(r.saldo)}</p>
      ${htmlBoletos(r)}
      <div class="acciones no-imprimir"><button class="btn" onclick="window.print()">Imprimir boletos</button><button class="btn primario" id="otra">Nueva venta</button></div>
    </div>`;
  $("#otra").onclick = () => { nuevaVenta(); abrir("vender"); };
}

/* ---------- reservas ---------- */

async function vistaReservas(el) {
  const puedeCobrar = ["taquilla", "admin"].includes(sesion.rol);
  el.innerHTML = `
    <h2>Reservas y cobros</h2>
    <div class="tarjeta"><div class="fila">
      <label>Buscar<input id="rq" placeholder="Folio o nombre del cliente"></label>
      <label>Estado<select id="re"><option value="">Todas</option><option>Pendiente</option><option>Pagada</option><option>Cancelada</option></select></label>
      <button class="btn primario" id="rb">Buscar</button>
    </div>${puedeCobrar ? "" : `<p class="nota">Tu rol solo puede consultar reservas; cobrar y cancelar es de taquilla.</p>`}</div>
    <div class="tarjeta"><div id="tabla"></div></div>`;
  const cargar = async () => {
    const lista = await api("GET", `pagos/reservas?estado=${encodeURIComponent($("#re").value)}&q=${encodeURIComponent($("#rq").value)}`);
    $("#tabla").innerHTML = lista.length ? `<table><tr><th>Folio</th><th>Fecha</th><th>Cliente</th><th class="num">Boletos</th><th class="num">Total</th><th class="num">Pagado</th><th class="num">Saldo</th><th>Estado</th></tr>
      ${lista.map((r) => `<tr class="${puedeCobrar ? "click" : ""}" data-folio="${r.folio}"><td>${r.folio}</td><td>${esc(String(r.fecha_compra).slice(0, 16))}</td><td>${esc(r.cliente)}</td><td class="num">${r.boletos}</td><td class="num">${dinero(r.total)}</td><td class="num">${dinero(r.pagado)}</td><td class="num">${r.saldo < 0 ? `<span title="Saldo a favor del cliente">${dinero(r.saldo)}</span>` : dinero(r.saldo)}</td><td>${estado(r.estado)}</td></tr>`).join("")}</table>`
      : `<div class="vacio">No hay reservas con esos filtros.</div>`;
    if (puedeCobrar) document.querySelectorAll("#tabla tr[data-folio]").forEach((tr) => tr.onclick = () => detalleReserva(Number(tr.dataset.folio), cargar));
  };
  $("#rb").onclick = () => cargar().catch((e) => aviso(e.message, "mal"));
  $("#rq").onkeydown = (e) => { if (e.key === "Enter") $("#rb").click(); };
  await cargar();
}

async function detalleReserva(folio, refrescar) {
  const r = await api("GET", "ventas/reservas/" + folio);
  const editable = r.estado === "Pendiente";
  modal(`
    <h2>Reserva ${r.folio} ${estado(r.estado)}</h2>
    <p>${esc(r.cliente)} · ${esc(r.fecha_compra)}<br>Total <b>${dinero(r.total)}</b> · Pagado <b>${dinero(r.pagado)}</b> · Saldo <b>${dinero(r.saldo)}</b></p>
    <table><tr><th>Boleto</th><th>Corrida</th><th>Asiento</th><th>Pasajero</th><th class="num">Precio</th><th>Estado</th><th></th></tr>
      ${r.detalle_boletos.map((b) => `<tr><td>${b.id_boleto}</td><td>${esc(b.nombre_ruta)}<br><small>${fechaLarga(b.fecha)} ${hora(b.hora_salida)}</small></td><td>${b.num_asiento}</td><td>${esc(b.nombre_pasajero)}<br><small>${esc(b.tipo_pasajero)}</small></td><td class="num">${dinero(b.precio_final)}</td><td>${estado(b.estado)}</td>
      <td>${b.estado === "Apartado" || b.estado === "Pagado" ? `<button class="btn chico" data-asiento="${b.id_boleto}">Cambiar asiento</button>` : ""}</td></tr>`).join("")}
    </table>
    ${editable && r.saldo > 0 ? `<div class="tarjeta" style="margin-top:14px"><h3>Cobrar saldo</h3>${formPago(r, async () => { cerrarModal(); await refrescar(); detalleReserva(folio, refrescar); })}</div>` : ""}
    <div class="acciones">
      ${r.estado !== "Cancelada" ? `<button class="btn" id="imp">Ver / imprimir boletos</button>` : ""}
      ${editable ? `<button class="btn peligro" id="canc">Cancelar reserva</button>` : ""}
    </div>`);
  document.querySelectorAll("[data-asiento]").forEach((b) => b.onclick = async () => {
    const n = prompt("Nuevo número de asiento:");
    if (!n) return;
    try {
      await api("POST", `ventas/boletos/${b.dataset.asiento}/asiento`, { asiento: Number(n) });
      aviso("Asiento cambiado", "bien");
      detalleReserva(folio, refrescar);
    } catch (e) { aviso(e.message, "mal"); }
  });
  const imp = $("#imp");
  if (imp) imp.onclick = () => modal(`<h2>Boletos · folio ${r.folio}</h2>${htmlBoletos(r)}<div class="acciones no-imprimir"><button class="btn primario" onclick="window.print()">Imprimir</button></div>`);
  const canc = $("#canc");
  if (canc) canc.onclick = async () => {
    if (!confirm(`¿Cancelar la reserva ${folio}?`)) return;
    try {
      await api("POST", `ventas/reservas/${folio}/cancelar`);
      aviso("Reserva cancelada; asientos liberados", "bien");
      cerrarModal();
      refrescar();
    } catch (e) { aviso(e.message, "mal"); }
  };
}

/* ---------- corridas ---------- */

async function vistaCorridas(el) {
  const puedeEditar = ["logistica", "admin"].includes(sesion.rol);
  const lista = await api("GET", "catalogo/corridas/todas");
  let form = "";
  if (puedeEditar) {
    const o = await api("GET", "catalogo/opciones");
    const manana = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
    form = `<div class="tarjeta"><h3>Programar corrida</h3><form id="form-corrida">
      <div class="fila">
        <label>Ruta<select name="id_ruta">${o.rutas.map((r) => `<option value="${r.id_ruta}" data-dur="${r.duracion_aprox}">${esc(r.nombre_ruta)} (${hora(r.duracion_aprox)} h)</option>`).join("")}</select></label>
        <label>Autobús<select name="id_autobus">${o.autobuses.map((a) => `<option value="${a.id_autobus}">${esc(a.placa)} · ${esc(a.clase)} · ${a.capacidad} lugares</option>`).join("")}</select></label>
        <label>Conductor<select name="id_conductor">${o.conductores.map((c) => `<option value="${c.id_conductor}">${esc(c.nombre)}</option>`).join("")}</select></label>
      </div>
      <div class="fila">
        <label>Fecha<input type="date" name="fecha" value="${manana}" required></label>
        <label>Sale<input type="time" name="hora_salida" value="08:00" required></label>
        <label>Llega<input type="time" name="hora_llegada" required></label>
        <label>Precio base<input type="number" step="0.01" name="precio_base" value="250" required></label>
        <button class="btn primario">Programar</button>
      </div></form></div>`;
  }
  el.innerHTML = `<h2>Corridas</h2>${form}
    <div class="tarjeta"><table><tr><th>#</th><th>Fecha</th><th>Ruta</th><th>Autobús</th><th>Conductor</th><th class="num">Precio</th><th class="num">Libres</th><th class="num">Ocupación</th><th>Estado</th>${puedeEditar ? "<th></th>" : ""}</tr>
    ${lista.map((c) => `<tr><td>${c.id_corrida}</td><td>${fechaLarga(c.fecha)}<br><small>${hora(c.hora_salida)}–${hora(c.hora_llegada)}</small></td><td>${esc(c.nombre_ruta)}</td><td>${esc(c.placa)}<br><small>${esc(c.clase)}</small></td><td>${esc(c.conductor)}</td><td class="num">${dinero(c.precio_base)}</td><td class="num">${c.lugares_libres}/${c.capacidad}</td><td class="num">${c.ocupacion_pct}%</td><td>${estado(c.estado)}</td>
      ${puedeEditar ? `<td>${["Programada", "En curso"].includes(c.estado) ? `<select data-corrida="${c.id_corrida}" style="width:auto"><option value="">Cambiar…</option>${["Programada", "En curso", "Finalizada", "Cancelada"].filter((e) => e !== c.estado).map((e) => `<option>${e}</option>`).join("")}</select>` : ""}</td>` : ""}</tr>`).join("")}
    </table></div>`;
  if (!puedeEditar) return;
  const f = $("#form-corrida");
  const calcLlegada = () => {
    const dur = f.id_ruta.selectedOptions[0].dataset.dur.split(":").map(Number);
    const [h, m] = (f.hora_salida.value || "00:00").split(":").map(Number);
    const tot = (h * 60 + m + dur[0] * 60 + dur[1]) % 1440;
    f.hora_llegada.value = String(Math.floor(tot / 60)).padStart(2, "0") + ":" + String(tot % 60).padStart(2, "0");
  };
  f.id_ruta.onchange = f.hora_salida.onchange = calcLlegada;
  calcLlegada();
  f.onsubmit = async (ev) => {
    ev.preventDefault();
    const d = Object.fromEntries(new FormData(f));
    ["id_ruta", "id_autobus", "id_conductor"].forEach((k) => d[k] = Number(d[k]));
    d.precio_base = Number(d.precio_base);
    try {
      const c = await api("POST", "catalogo/corridas", d);
      aviso(`Corrida ${c.id_corrida} programada`, "bien");
      abrir("corridas");
    } catch (e) { aviso(e.message, "mal"); }
  };
  document.querySelectorAll("[data-corrida]").forEach((s) => s.onchange = async () => {
    if (!s.value) return;
    if (s.value === "Cancelada" && !confirm("Cancelar la corrida cancela también sus boletos. ¿Seguir?")) { s.value = ""; return; }
    try {
      await api("POST", `catalogo/corridas/${s.dataset.corrida}/estado`, { estado: s.value });
      aviso("Estado actualizado", "bien");
      abrir("corridas");
    } catch (e) { aviso(e.message, "mal"); s.value = ""; }
  });
}

/* ---------- reportes ---------- */

async function vistaReportes(el) {
  const [res, rutas, dias, clientes, ocup, agenda] = await Promise.all([
    api("GET", "reportes/resumen"), api("GET", "reportes/ventas-ruta"), api("GET", "reportes/ingresos-dia"),
    api("GET", "reportes/clientes-frecuentes"), api("GET", "reportes/ocupacion"), api("GET", "reportes/agenda-conductores"),
  ]);
  const max = Math.max(1, ...rutas.map((r) => r.ingresos));
  el.innerHTML = `<h2>Reportes</h2>
    <div class="kpis">
      <div class="kpi"><span>Ingresos cobrados</span><b>${dinero(res.ingresos_totales)}</b></div>
      <div class="kpi"><span>Boletos vendidos</span><b>${res.boletos_vendidos}</b></div>
      <div class="kpi"><span>Reservas pendientes</span><b>${res.reservas_pendientes}</b></div>
      <div class="kpi"><span>Por cobrar</span><b>${dinero(res.saldo_por_cobrar)}</b></div>
      <div class="kpi"><span>Corridas a la venta</span><b>${res.corridas_a_la_venta}</b></div>
      <div class="kpi"><span>Ocupación promedio</span><b>${res.ocupacion_promedio}%</b></div>
    </div>
    <div class="tarjeta"><h3>Ingresos por ruta</h3><div class="barras">
      ${rutas.map((r) => `<div class="b"><span>${esc(r.nombre_ruta)}</span><div class="riel"><div class="relleno" style="width:${(r.ingresos / max) * 100}%"></div></div><span class="num">${dinero(r.ingresos)} · ${r.boletos_vendidos}</span></div>`).join("")}
    </div></div>
    <div class="rejilla2" style="grid-template-columns:1fr 1fr">
      <div class="tarjeta"><h3>Ingresos por día</h3><table><tr><th>Día</th><th>Método</th><th class="num">Pagos</th><th class="num">Total</th></tr>
        ${dias.map((d) => `<tr><td>${esc(d.dia)}</td><td>${esc(d.metodo)}</td><td class="num">${d.pagos}</td><td class="num">${dinero(d.total)}</td></tr>`).join("")}</table></div>
      <div class="tarjeta"><h3>Clientes frecuentes</h3><table><tr><th>Cliente</th><th class="num">Reservas</th><th class="num">Boletos</th><th class="num">Comprado</th></tr>
        ${clientes.map((c) => `<tr><td>${esc(c.cliente)}</td><td class="num">${c.reservas}</td><td class="num">${c.boletos}</td><td class="num">${dinero(c.total_comprado)}</td></tr>`).join("")}</table></div>
    </div>
    <div class="rejilla2" style="grid-template-columns:1fr 1fr">
      <div class="tarjeta"><h3>Corridas más llenas</h3><table><tr><th>#</th><th>Ruta</th><th>Fecha</th><th class="num">Ocupación</th></tr>
        ${ocup.map((o) => `<tr><td>${o.id_corrida}</td><td>${esc(o.nombre_ruta)}</td><td>${fechaLarga(o.fecha)} ${hora(o.hora_salida)}</td><td class="num">${o.ocupacion_pct}%</td></tr>`).join("")}</table></div>
      <div class="tarjeta"><h3>Agenda de conductores</h3><div style="max-height:360px;overflow:auto"><table><tr><th>Conductor</th><th>Fecha</th><th>Ruta</th><th>Autobús</th></tr>
        ${agenda.map((a) => `<tr><td>${esc(a.conductor)}</td><td>${fechaLarga(a.fecha)} ${hora(a.hora_salida)}</td><td>${esc(a.nombre_ruta)}</td><td>${esc(a.placa)}</td></tr>`).join("")}</table></div></div>
    </div>`;
}

/* ---------- arquitectura y prueba de permisos ---------- */

const PRUEBAS = [
  { servicio: "catalogo", metodo: "GET", ruta: "catalogo/corridas", desc: "Ver corridas a la venta" },
  { servicio: "catalogo", metodo: "POST", ruta: "catalogo/corridas", cuerpo: {}, desc: "Programar una corrida" },
  { servicio: "ventas", metodo: "GET", ruta: "ventas/clientes?q=", desc: "Buscar clientes" },
  { servicio: "ventas", metodo: "POST", ruta: "ventas/comprar", cuerpo: {}, desc: "Vender boletos" },
  { servicio: "pagos", metodo: "GET", ruta: "pagos/reservas", desc: "Consultar reservas" },
  { servicio: "pagos", metodo: "POST", ruta: "pagos/pagos", cuerpo: {}, desc: "Registrar un pago" },
  { servicio: "reportes", metodo: "GET", ruta: "reportes/resumen", desc: "Ver reportes de ventas" },
  { servicio: "auth", metodo: "GET", ruta: "auth/me", desc: "Ver mi sesión" },
];

async function vistaArquitectura(el) {
  const est = await cargarEstado();
  const caja = (s) => {
    const l = String(s.lenguaje).startsWith("Java") ? "Java" : "Python";
    return `<div class="caja ${s.activo ? "on" : "off"}"><b>${esc(s.servicio)}</b><br><span class="leng ${l}">${esc(s.lenguaje)}</span><br><small>puerto ${s.puerto} · ${s.activo ? "activo" : "apagado"}</small></div>`;
  };
  const gw = est.find((s) => s.clave === "gateway");
  const resto = est.filter((s) => s.clave !== "gateway");
  el.innerHTML = `<h2>Microservicios y permisos</h2>
    <div class="tarjeta"><div class="arq">
      <div class="caja on"><b>Navegador</b><br><small>HTML + JavaScript</small></div>
      <div class="flecha">↓ HTTP + token JWT</div>
      ${gw ? caja(gw) : ""}
      <div class="flecha">↓ enruta y revisa el rol</div>
      <div class="fila-cajas">${resto.map(caja).join("")}</div>
      <div class="flecha">↓ cada servicio entra con su propio usuario de MySQL</div>
      <div class="caja on"><b>MySQL · boletos_autobus</b><br><small>vistas, funciones, procedimientos, triggers y roles</small></div>
    </div></div>
    <div class="tarjeta"><h3>Probar permisos de mi rol (${esc(sesion.rol)})</h3>
      <p class="nota">Manda una petición real a cada microservicio con tu token. Las de escritura van vacías a propósito: si tu rol tiene permiso, el servicio responde "datos incompletos" (400) en lugar de bloquearte (403).</p>
      <button class="btn primario" id="probar">Probar ahora</button>
      <table id="res-permisos" style="margin-top:12px"></table>
    </div>`;
  $("#probar").onclick = async () => {
    const filas = [];
    for (const p of PRUEBAS) {
      let codigo, msg;
      try {
        await api(p.metodo, p.ruta, p.cuerpo);
        codigo = 200; msg = "Permitido";
      } catch (e) {
        codigo = e.estado; msg = e.message;
      }
      const permitido = codigo !== 403 && codigo !== 401;
      filas.push(`<tr><td>${esc(p.desc)}</td><td><code>${p.metodo} /api/${esc(p.ruta.split("?")[0])}</code></td><td>${codigo || "-"}</td><td class="${permitido ? "permiso-ok" : "permiso-no"}">${permitido ? "✔ Permitido" : "✖ Bloqueado"}</td><td><small>${esc(permitido && codigo !== 200 ? "Llegó al servicio: " + msg : codigo === 200 ? "" : msg)}</small></td></tr>`);
    }
    $("#res-permisos").innerHTML = `<tr><th>Operación</th><th>Petición</th><th>HTTP</th><th>Resultado</th><th>Detalle</th></tr>` + filas.join("");
  };
}

/* ---------- inicio ---------- */

setInterval(cargarEstado, 15000);
const previa = leerSesion();
if (previa) {
  sesion = previa;
  api("GET", "auth/me").then(entrar).catch(() => salir());
} else {
  cargarEstado();
}
