// 拍照读营养成分表（AI vision）：可用性 + 识别。本地模式由 proxy 路由到本地 handler。
import api from '@/api'
import type { NutritionLabelScanResult, NutritionLabelScanStatus } from '@/utils/nutritionLabelScan'

// 识别要等模型看完图，默认的 10s 请求超时不够
export const NUTRITION_SCAN_TIMEOUT = 150000

export function fetchNutritionScanStatus(): Promise<NutritionLabelScanStatus> {
  return api.get('/nutrition/scan-label')
}

/** 上传一张（已裁剪压缩的）营养成分表图片，返回识别结果；不落库。 */
export function scanNutritionLabel(image: Blob): Promise<NutritionLabelScanResult> {
  const form = new FormData()
  form.append('file', image, 'label.jpg')
  return api.post('/nutrition/scan-label', form, {
    headers: { 'Content-Type': 'multipart/form-data' },
    timeout: NUTRITION_SCAN_TIMEOUT,
  })
}
