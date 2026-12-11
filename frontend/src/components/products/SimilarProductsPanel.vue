<template>
  <v-card v-if="items.length" variant="tonal" class="mt-4">
    <v-card-title class="text-subtitle-2 py-2">
      {{ t('products.similarProductsTitle') }}
    </v-card-title>
    <v-list density="compact">
      <v-list-item v-for="item in items" :key="item.id">
        <v-list-item-title class="d-flex align-center flex-wrap ga-2">
          {{ item.name }}
          <v-chip v-if="item.spec_group_name" size="x-small" color="primary" variant="tonal">
            {{ item.spec_group_name }}
          </v-chip>
        </v-list-item-title>
        <v-list-item-subtitle>
          {{ item.ingredient_name || '' }}
          <span v-if="item.barcodes?.length"> · {{ item.barcodes.join(' / ') }}</span>
        </v-list-item-subtitle>
        <template #append>
          <div class="d-flex flex-wrap ga-1 justify-end">
            <v-btn
              v-for="action in item.actions"
              :key="action"
              size="x-small"
              variant="tonal"
              @click="emit('action', { action, product: item })"
            >
              {{ actionLabel(action) }}
            </v-btn>
          </div>
        </template>
      </v-list-item>
    </v-list>
  </v-card>
</template>

<script setup lang="ts">
import { onBeforeUnmount, ref, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import api from '@/api'

const { t } = useI18n()

const props = defineProps<{
  name?: string
  ingredientId?: number | null
  barcode?: string
  excludeProductId?: number | null
}>()

const emit = defineEmits<{
  action: [payload: { action: string; product: any }]
}>()

const items = ref<any[]>([])
let timer: ReturnType<typeof setTimeout> | null = null
let seq = 0

function actionLabel(action: string) {
  const labels: Record<string, string> = {
    use_existing: t('products.similarUseExisting'),
    join_group: t('products.similarJoinGroup'),
    merge: t('products.similarMerge'),
    open: t('products.similarOpen'),
    append_barcode: t('products.similarAppendBarcode'),
  }
  return labels[action] || action
}

async function load() {
  const name = (props.name || '').trim()
  const barcode = (props.barcode || '').trim()
  if (!name && !barcode && !props.ingredientId) {
    items.value = []
    return
  }
  const current = ++seq
  try {
    const params: Record<string, any> = {}
    if (name) params.name = name
    if (barcode) params.barcode = barcode
    if (props.ingredientId) params.ingredient_id = props.ingredientId
    if (props.excludeProductId) params.exclude_product_id = props.excludeProductId
    const resp = await api.get('/products/similar', { params })
    if (current === seq) items.value = resp.data || resp || []
  } catch {
    if (current === seq) items.value = []
  }
}

function schedule() {
  if (timer) clearTimeout(timer)
  timer = setTimeout(load, 300)
}

watch(() => [props.name, props.ingredientId, props.barcode], schedule, { immediate: true })
onBeforeUnmount(() => { if (timer) clearTimeout(timer) })
</script>
