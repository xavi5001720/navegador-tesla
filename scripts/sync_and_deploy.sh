#!/bin/bash
# ═══════════════════════════════════════════════════════════════
#  sync_and_deploy.sh
#  Sincroniza el inventario local con la web y despliega
#  a Vercel. Programado para ejecutarse cada noche a la 1:30.
# ═══════════════════════════════════════════════════════════════

set -e

LOG_FILE="/home/xavi/proyectos-antigravity/2-navegador-tesla/scripts/sync_deploy.log"
SRC="/home/xavi/proyectos-antigravity/1-referidos/inventarios"
DST="/home/xavi/proyectos-antigravity/2-navegador-tesla/public/data"
IMG_SRC="/home/xavi/proyectos-antigravity/1-referidos/inventarios/img"
IMG_DST="/home/xavi/proyectos-antigravity/2-navegador-tesla/public/img"
WEB_DIR="/home/xavi/proyectos-antigravity/2-navegador-tesla"

echo "" >> "$LOG_FILE"
echo "══════════════════════════════════" >> "$LOG_FILE"
echo "$(date '+%Y-%m-%d %H:%M:%S') — Iniciando sync" >> "$LOG_FILE"

# 0. Aplicar posibles ediciones hechas en la nube (/gestion-chuches) al inventario local
curl -s -H "x-admin-user: xavi" -H "x-admin-pass: 5001720" "http://localhost:3001/api/chuches/admin?limit=1" > /dev/null 2>&1 || true

# 0.5. Importar nuevos productos vendidos en AliExpress que no estén en el catálogo
echo "🛍️ Sincronizando ventas recientes de AliExpress..." >> "$LOG_FILE"
/home/xavi/milena/bin/python3 /home/xavi/proyectos-antigravity/1-referidos/sync_ventas_aliexpress.py >> "$LOG_FILE" 2>&1 || true

# 0.6. Desactivado: verificar_y_unificar_links marcaba erróneamente como caídos productos activos fuera del programa de afiliados
# echo "🔗 Verificando estado de enlaces y backup_links..." >> "$LOG_FILE"
# /home/xavi/milena/bin/python3 /home/xavi/proyectos-antigravity/1-referidos/verificar_y_unificar_links.py >> "$LOG_FILE" 2>&1 || true

# 1. Copiar ficheros del inventario (JSON)
echo "📂 Copiando inventario JSON..." >> "$LOG_FILE"
cp "$SRC/inventario_global.json" "$DST/inventario_global.json"
cp "$SRC/comentarios.json"       "$DST/comentarios.json"
cp "$SRC/votos_globales.json"    "$DST/votos_globales.json"
cp "$SRC/referidos_tesla.json"   "$DST/referidos_tesla.json"
if [ -f "$SRC/topics.json" ]; then
  cp "$SRC/topics.json"          "$DST/topics.json"
fi
echo "✅ Inventario JSON copiado" >> "$LOG_FILE"

# 2. Sincronizar imágenes nuevas (solo copia las que faltan, no borra nada)
echo "🖼️  Sincronizando imágenes..." >> "$LOG_FILE"
rsync -a --ignore-existing "$IMG_SRC/" "$IMG_DST/" >> "$LOG_FILE" 2>&1
echo "✅ Imágenes sincronizadas" >> "$LOG_FILE"

# 3. Desplegar a Vercel
echo "🚀 Desplegando a Vercel..." >> "$LOG_FILE"
cd "$WEB_DIR"
npx vercel --prod --yes >> "$LOG_FILE" 2>&1

echo "✅ Deploy completado a las $(date '+%H:%M:%S')" >> "$LOG_FILE"
