<!-- frontend/src/components/nutrition/NutritionLabelScanButton.vue -->
<!-- 拍照识别营养成分表：拍照 / 选图 → 框选 → 识别，结果通过 scanned 事件交给营养编辑器预填。
     可用性由 GET /nutrition/scan-label 决定：管理员未开放 / AI 未配置时整个不渲染，
     今日次数用完时保留入口但禁用并提示。只识别不落库，保存仍走各编辑器原有链路。 -->
<template>
  <div v-if="visible" class="d-flex align-center flex-wrap">
    <v-menu>
      <template #activator="{ props: menuProps }">
        <v-btn
          v-bind="menuProps"
          size="small"
          variant="tonal"
          color="primary"
          prepend-icon="mdi-camera-outline"
          append-icon="mdi-menu-down"
          :disabled="disabled || scanning"
          :loading="scanning"
        >
          {{ t('nutritionScan.button') }}
        </v-btn>
      </template>
      <v-list density="compact">
        <v-list-item prepend-icon="mdi-camera" :title="t('nutritionScan.takePhoto')" @click="pickFrom('camera')" />
        <v-list-item prepend-icon="mdi-image-outline" :title="t('nutritionScan.pickImage')" @click="pickFrom('file')" />
      </v-list>
    </v-menu>
    <span v-if="disabled" class="text-caption text-warning ms-2">{{ t('nutritionScan.limitReached') }}</span>
    <span v-else-if="remaining != null" class="text-caption text-medium-emphasis ms-2">
      {{ t('nutritionScan.remaining', { count: remaining }) }}
    </span>

    <!-- capture=environment：手机浏览器直接调后置摄像头；桌面端该属性被忽略，仍是选文件 -->
    <input ref="cameraInput" type="file" accept="image/*" capture="environment" hidden @change="onPick" />
    <input ref="fileInput" type="file" accept="image/*" hidden @change="onPick" />

    <v-dialog v-model="cropDialog" max-width="720" persistent>
      <v-card>
        <v-card-title class="d-flex align-center">
          {{ t('nutritionScan.cropTitle') }}
          <v-spacer />
          <v-btn icon="mdi-close" variant="text" size="small" :disabled="scanning" @click="closeCrop" />
        </v-card-title>
        <v-card-text>
          <div class="scan-cropper">
            <cropper
              v-if="cropSrc"
              :src="cropSrc"
              :resize="{ image: true }"
              image-restriction="stencil"
              @change="onCropChange"
            />
          </div>
          <div class="text-caption text-medium-emphasis mt-2">{{ t('nutritionScan.cropHint') }}</div>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" :disabled="scanning" @click="closeCrop">{{ t('common.cancel') }}</v-btn>
          <v-btn color="primary" :loading="scanning" @click="recognize">
            {{ scanning ? t('nutritionScan.recognizing') : t('nutritionScan.recognize') }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue'
import { useI18n } from 'vue-i18n'
import { Cropper } from 'vue-advanced-cropper'
import 'vue-advanced-cropper/dist/style.css'
import { fetchNutritionScanStatus, scanNutritionLabel } from '@/api/nutritionScan'
import { useGlobalSnackbar } from '@/composables/useGlobalSnackbar'
import {
  scanWarningMessage,
  type NutritionLabelScanResult,
} from '@/utils/nutritionLabelScan'

// 长边压到这个尺寸以内再上传：模型侧够看清表格，上传也快（后端不装图像库，压缩只在客户端做）
const MAX_EDGE = 1600
const JPEG_QUALITY = 0.88
// 警告最多拼几条进提示，其余让用户在表里核对
const MAX_WARNINGS_SHOWN = 4

const emit = defineEmits<{
  (e: 'scanned', result: NutritionLabelScanResult): void
}>()

const { t } = useI18n()
const { notify } = useGlobalSnackbar()

const visible = ref(false)
const disabled = ref(false)
const remaining = ref<number | null>(null)
const scanning = ref(false)
const cropDialog = ref(false)
const cropSrc = ref('')
const cameraInput = ref<HTMLInputElement | null>(null)
const fileInput = ref<HTMLInputElement | null>(null)

let cropCanvas: HTMLCanvasElement | null = null
let cropUrl = ''

onMounted(async () => {
  try {
    const status = await fetchNutritionScanStatus()
    // 额度用完：保留入口但禁用并提示；管理员未开放 / AI 未配置等：不渲染
    visible.value = status.available || status.reason === 'limit_reached'
    disabled.value = !status.available
    remaining.value = status.remaining
  } catch {
    visible.value = false
  }
})

onBeforeUnmount(releaseCrop)

function releaseCrop() {
  if (cropUrl) URL.revokeObjectURL(cropUrl)
  cropUrl = ''
  cropSrc.value = ''
}

function pickFrom(source: 'camera' | 'file') {
  const input = source === 'camera' ? cameraInput.value : fileInput.value
  if (!input) return
  // 清掉上次的值：同一张图重选也要触发 change
  input.value = ''
  input.click()
}

function onPick(event: Event) {
  const file = (event.target as HTMLInputElement).files?.[0]
  if (!file) return
  if (!file.type.startsWith('image/')) {
    notify(t('nutritionScan.pickFailed'), 'error')
    return
  }
  releaseCrop()
  cropUrl = URL.createObjectURL(file)
  cropSrc.value = cropUrl
  cropCanvas = null
  cropDialog.value = true
}

function onCropChange({ canvas }: { canvas: HTMLCanvasElement }) {
  cropCanvas = canvas
}

function closeCrop() {
  cropDialog.value = false
  releaseCrop()
}

/** 把裁剪结果缩到长边 MAX_EDGE 以内，输出 JPEG。 */
function croppedImageBlob(): Promise<Blob> {
  return new Promise((resolve, reject) => {
    const source = cropCanvas
    if (!source) {
      reject(new Error('no crop canvas'))
      return
    }
    const scale = Math.min(1, MAX_EDGE / Math.max(source.width, source.height))
    const out = document.createElement('canvas')
    out.width = Math.max(1, Math.round(source.width * scale))
    out.height = Math.max(1, Math.round(source.height * scale))
    const ctx = out.getContext('2d')
    if (!ctx) {
      reject(new Error('no 2d context'))
      return
    }
    ctx.drawImage(source, 0, 0, out.width, out.height)
    out.toBlob(
      blob => (blob ? resolve(blob) : reject(new Error('toBlob failed'))),
      'image/jpeg',
      JPEG_QUALITY,
    )
  })
}

async function recognize() {
  if (scanning.value) return
  let blob: Blob
  try {
    blob = await croppedImageBlob()
  } catch {
    notify(t('nutritionScan.pickFailed'), 'error')
    return
  }
  scanning.value = true
  try {
    const result = await scanNutritionLabel(blob)
    emit('scanned', result)
    notify(scanNotice(result), result.warnings.length ? 'warning' : 'success')
    cropDialog.value = false
    releaseCrop()
  } catch (e: any) {
    // 留在框选界面：识别失败多半是照片问题，重新框选再试即可
    notify(e?.userMessage || e?.message || t('errors.unknown'), 'error')
  } finally {
    scanning.value = false
  }
}

function scanNotice(result: NutritionLabelScanResult): string {
  const parts = [t('nutritionScan.applied', { count: result.nutrients.length })]
  if (result.product_name) parts.push(t('nutritionScan.productNameApplied', { name: result.product_name }))
  for (const warning of result.warnings.slice(0, MAX_WARNINGS_SHOWN)) {
    const { key, params } = scanWarningMessage(warning)
    const fixed = warning.code === 'unit_unknown' && !warning.unit
      ? { ...params, unit: t('nutritionScan.unitMissing') }
      : params
    parts.push(t(key, fixed))
  }
  return parts.join('；')
}
</script>

<style scoped>
.scan-cropper {
  height: 420px;
  background: #f5f5f5;
}
</style>
