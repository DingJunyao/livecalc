<template>
  <div class="heatmap-canvas">
    <div ref="mapEl" class="heatmap-map" :style="mapStyle" />
    <!-- 底图切换（右上角；与商家地图同一份 map-config，可用底图 ≤1 时隐藏） -->
    <div v-if="availableEngines.length > 1" class="heatmap-engine-switch">
      <v-btn-group density="compact" divided>
        <v-btn
          v-for="e in availableEngines"
          :key="e"
          size="x-small"
          :color="currentEngine === e ? 'primary' : 'default'"
          :variant="currentEngine === e ? 'elevated' : 'outlined'"
          @click="switchEngine(e)"
        >
          {{ e === 'osm' ? 'OSM' : (mapEngineNames[e] || e) }}
        </v-btn>
      </v-btn-group>
    </div>
    <!-- 图例：分档色块 + 区间（buckets 缺省时只显示色序） -->
    <div v-if="buckets && buckets.p50 != null" class="heatmap-legend">
      <div
        v-for="(seg, i) in legendSegments"
        :key="i"
        class="legend-item"
      >
        <span class="legend-dot" :style="{ background: seg.color }" />
        <span class="legend-label">{{ seg.label }}</span>
      </div>
    </div>
    <div v-if="!loading && !items.length" class="heatmap-empty">
      <v-icon size="40" color="medium-emphasis">mdi-map-marker-off-outline</v-icon>
      <div class="text-body-2 mt-2">{{ emptyText }}</div>
    </div>
  </div>
</template>

<script setup lang="ts">
// 商家物价热力图画布：Leaflet 统一渲染（底图可切高德/百度/腾讯/天地图/OSM 瓦片），
// 每商家一个 circleMarker 按价格分位分档着色，点击弹商家名+价格。
// 不走 mapEngineManager 的 SDK 分支：热力覆盖层是 Leaflet 专属能力，
// 统一用 Leaflet 瓦片，保证所有部署一致。
// 底图切换：与商家地图同一份 /merchants/map-config（enabled + default + key）。
// 百度瓦片需要 Baidu CRS（与标准 CRS 不同），故切底图直接重建整个地图实例；
// 商家坐标存 WGS84，按底图坐标系换算后再落点（gcj02/bd09），与商家地图同口径。
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import L from 'leaflet'
import 'leaflet.chinatmsproviders'
import { formatMoney } from '@/utils/currency'
import { useUserCurrency } from '@/composables/useUserCurrency'
import { api } from '@/api'
import { mapEngineNames } from '@/utils/map/mapTypes'
import type { MapEngineType } from '@/utils/map/mapTypes'
import { convertCoordinate, getCoordinateSystem } from '@/utils/coordinateTransform'

export interface HeatmapItem {
  merchant_id: number
  name: string
  latitude: number
  longitude: number
  price: number
  is_stale: boolean
  sample_count: number
  price_index?: number | null
}

interface Buckets {
  p25?: number | null
  p50?: number | null
  p75?: number | null
  p90?: number | null
}

const props = withDefaults(defineProps<{
  items?: HeatmapItem[]
  buckets?: Buckets | null
  loading?: boolean
  emptyText?: string
  /** item=显示价格；overall=显示物价指数 */
  mode?: 'item' | 'overall'
  /** 底图瓦片：osm | amap */
  engine?: 'osm' | 'amap'
  /** 高度延伸到视口底部（默认固定 420px） */
  fill?: boolean
}>(), {
  items: () => [],
  buckets: null,
  loading: false,
  emptyText: '',
  mode: 'item',
  engine: 'osm',
  fill: false,
})

const { t } = useI18n()
const { currency: userCurrency } = useUserCurrency()

const mapEl = ref<HTMLDivElement | null>(null)
let map: L.Map | null = null
let tileLayers: L.TileLayer[] = []
let markerGroup: L.LayerGroup | null = null

// ---- 视口填充高度（fill 模式：地图延伸到视口底部） ----
const fillHeight = ref<number | null>(null)
const mapStyle = computed(() =>
  fillHeight.value != null ? { height: `${fillHeight.value}px` } : undefined)

let fillSeq = 0

async function updateFillHeight() {
  if (!props.fill || !mapEl.value) return
  const seq = ++fillSeq
  // 文档坐标量测：rect.top 是视口相对值，切 tab 时带着上一个 tab 的滚动位
  // 会把可用高度量大、地图超高把页面顶出滚动条
  const top = mapEl.value.getBoundingClientRect().top + window.scrollY
  const available = window.innerHeight - top
  const clamped = available < 300
  fillHeight.value = Math.floor(Math.max(available, 300))
  if (clamped) return
  await nextTick()
  if (seq !== fillSeq) return
  // 兜底：地图下方若仍有未知占位，按实际溢出量收缩（宁可底边留缝也不出滚动条）
  const overflow = document.documentElement.scrollHeight - window.innerHeight
  if (overflow > 0) {
    fillHeight.value = Math.max(300, fillHeight.value - overflow)
    if (map) {
      map.invalidateSize()
      renderMarkers()
    }
  }
}

function onWindowResize() {
  const prev = fillHeight.value
  updateFillHeight()
  if (fillHeight.value !== prev && map) {
    map.invalidateSize()
    renderMarkers()
  }
}

// ---- 底图切换 ----
const availableEngines = ref<MapEngineType[]>([])
const currentEngine = ref<MapEngineType>(props.engine)
const tiandituKey = ref<string>('')

/** 与商家地图同一份配置：enabled 列表 + 默认底图 + 天地图 key。失败时不出切换器（保持当前底图）。 */
async function loadMapConfig() {
  try {
    const config = await api.get('/merchants/map-config')
    const enabled: string[] = config?.available_maps || []
    const order: MapEngineType[] = ['amap', 'baidu', 'tencent', 'tianditu', 'osm']
    availableEngines.value = order.filter(e => enabled.includes(e))
    tiandituKey.value = config?.map_api_keys?.tianditu?.token || ''
    if (config?.default_map && enabled.includes(config.default_map)) {
      currentEngine.value = config.default_map
    }
  } catch {
    availableEngines.value = []
  }
}

function buildTileLayers(engine: MapEngineType): L.TileLayer[] {
  const anyLayer = L.tileLayer as any
  if (engine === 'amap') {
    return [anyLayer.chinaProvider('GaoDe.Normal.Map', { maxZoom: 18 })]
  }
  if (engine === 'tencent') {
    return [anyLayer.chinaProvider('Tencent.Normal.Map', { maxZoom: 18 })]
  }
  if (engine === 'tianditu') {
    const opts = { key: tiandituKey.value, maxZoom: 18, minZoom: 5 }
    // 底图 + 注记层（与 TiandituEngine 一致）
    return [
      anyLayer.chinaProvider('TianDiTu.Normal.Map', opts),
      anyLayer.chinaProvider('TianDiTu.Normal.Annotion', opts),
    ]
  }
  if (engine === 'baidu') {
    return [anyLayer.chinaProvider('Baidu.Normal.Map', { maxZoom: 18, minZoom: 5 })]
  }
  return [L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap contributors', maxZoom: 19,
  })]
}

/** 数据库存 WGS84：按当前底图坐标系换算落点（商家地图同口径）。 */
function displayCoord(lat: number, lng: number): [number, number] {
  const cs = getCoordinateSystem(currentEngine.value)
  if (cs !== 'wgs84') {
    const c = convertCoordinate(lat, lng, 'wgs84', cs)
    return [c.lat, c.lng]
  }
  return [lat, lng]
}

function destroyMap() {
  map?.remove()
  map = null
  tileLayers = []
  markerGroup = null
}

function switchEngine(engine: MapEngineType) {
  if (engine === currentEngine.value) return
  currentEngine.value = engine
  // 百度用 Baidu CRS、其余用标准 CRS → 直接重建地图实例（renderMarkers 会重新 fitBounds）
  destroyMap()
  initMap()
}

// 分档色（绿→红）
const COLORS = ['#2e7d32', '#7cb342', '#f9a825', '#ef6c00', '#c62828']

interface LegendSeg {
  color: string
  label: string
}

const legendSegments = computed<LegendSeg[]>(() => {
  const b = props.buckets
  if (!b || b.p50 == null) return []
  const fmt = (v: number | null | undefined) =>
    v == null ? '—' : (props.mode === 'overall'
      ? String(Math.round(v * 10) / 10)
      : formatMoney(v, userCurrency.value))
  return [
    { color: COLORS[0], label: `≤ ${fmt(b.p25)}` },
    { color: COLORS[1], label: `${fmt(b.p25)} ~ ${fmt(b.p50)}` },
    { color: COLORS[2], label: `${fmt(b.p50)} ~ ${fmt(b.p75)}` },
    { color: COLORS[3], label: `${fmt(b.p75)} ~ ${fmt(b.p90)}` },
    { color: COLORS[4], label: `> ${fmt(b.p90)}` },
  ]
})

function colorFor(price: number): string {
  const b = props.buckets
  if (!b || b.p50 == null) return COLORS[1]
  if (price <= (b.p25 ?? b.p50)) return COLORS[0]
  if (price <= b.p50) return COLORS[1]
  if (price <= (b.p75 ?? b.p50)) return COLORS[2]
  if (price <= (b.p90 ?? b.p75 ?? b.p50)) return COLORS[3]
  return COLORS[4]
}

function renderMarkers() {
  if (!map || !markerGroup) return
  markerGroup.clearLayers()
  const pts: Array<[number, number]> = []
  for (const item of props.items) {
    const [lat, lng] = displayCoord(item.latitude, item.longitude)
    pts.push([lat, lng])
    const color = colorFor(item.price)
    const label = props.mode === 'overall'
      ? `${t('compare.priceIndexUnit')}: ${Math.round((item.price_index ?? 0) * 10) / 10}`
      : formatMoney(item.price, userCurrency.value)
    const marker = L.circleMarker([lat, lng], {
      radius: 9,
      color,
      fillColor: color,
      fillOpacity: 0.65,
      weight: 1.5,
    })
    marker.bindPopup(
      `<strong>${item.name}</strong><br/>${label} / ${t('compare.trendUnitJin')}` +
      (item.is_stale ? `<br/><span style="color:#9e9e9e">${t('compare.staleHint')}</span>` : '') +
      (item.sample_count ? `<br/><span style="color:#9e9e9e">${item.sample_count} ${t('compare.sampleCountUnit')}</span>` : ''),
    )
    markerGroup.addLayer(marker)
  }
  // fitBounds 到全部点（换算后的落点，与标记同坐标系）
  if (pts.length) {
    const lats = pts.map(p => p[0])
    const lngs = pts.map(p => p[1])
    map.fitBounds([
      [Math.min(...lats), Math.min(...lngs)],
      [Math.max(...lats), Math.max(...lngs)],
    ], { padding: [32, 32], maxZoom: 15 })
  }
}

function initMap() {
  if (!mapEl.value || map) return
  const options: L.MapOptions = { center: [34.5, 113.6], zoom: 10, zoomControl: true }
  if (currentEngine.value === 'baidu') {
    const baiduCrs = (L as any).CRS.Baidu
    if (baiduCrs) {
      options.crs = baiduCrs
    } else {
      // 开发日志用英文：控制台文案会被 check:i18n:sources 当成硬编码中文
      console.warn('[HeatMapCanvas] Baidu CRS unavailable, falling back to OSM')
      currentEngine.value = 'osm'
    }
  }
  map = L.map(mapEl.value, options)
  tileLayers = buildTileLayers(currentEngine.value)
  for (const tl of tileLayers) tl.addTo(map)
  markerGroup = L.layerGroup().addTo(map)
  renderMarkers()
}

// 先量测 fill 高度，再取底图配置并初始化（默认底图可能不是 OSM）；取配置失败也会走默认 OSM
onMounted(async () => {
  updateFillHeight()
  window.addEventListener('resize', onWindowResize)
  await loadMapConfig()
  initMap()
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', onWindowResize)
  destroyMap()
})

watch(() => [props.items, props.buckets], () => renderMarkers(), { deep: true })
</script>

<style scoped>
.heatmap-canvas {
  position: relative;
}
.heatmap-map {
  width: 100%;
  height: 420px;
  border-radius: 8px;
  border: 1px solid rgba(0, 0, 0, 0.12);
  z-index: 0;
}
.heatmap-legend {
  position: absolute;
  right: 12px;
  bottom: 12px;
  z-index: 500;
  background: rgba(255, 255, 255, 0.94);
  border-radius: 8px;
  padding: 8px 10px;
  display: flex;
  flex-direction: column;
  gap: 4px;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.2);
}
/* 底图切换：右上角（左上角被 Leaflet 缩放控件占用） */
.heatmap-engine-switch {
  position: absolute;
  top: 8px;
  inset-inline-end: 8px;
  z-index: 500;
}
.heatmap-engine-switch :deep(.v-btn) {
  background: rgba(255, 255, 255, 0.92);
}
.legend-item {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
}
.legend-dot {
  width: 10px;
  height: 10px;
  border-radius: 50%;
  flex-shrink: 0;
}
.heatmap-empty {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  z-index: 500;
  background: rgba(255, 255, 255, 0.7);
  pointer-events: none;
}
</style>
