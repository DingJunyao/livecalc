<template>
  <v-dialog :model-value="modelValue" max-width="760" @update:model-value="emit('update:modelValue', $event)">
    <v-card>
      <v-card-title class="d-flex align-center pa-4">
        <span class="text-h6">{{ t('products.specGroupManage') }}</span>
        <v-spacer />
        <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="close" />
      </v-card-title>
      <v-card-text>
        <div class="d-flex align-center ga-2 mb-4">
          <v-btn color="primary" variant="tonal" prepend-icon="mdi-plus" @click="showCreate = !showCreate">
            {{ t('products.specGroupCreate') }}
          </v-btn>
          <v-spacer />
          <v-btn icon="mdi-refresh" variant="text" :loading="loading" @click="loadGroups" />
        </div>

        <v-expand-transition>
          <v-card v-if="showCreate" variant="tonal" class="mb-4 pa-4">
            <v-text-field
              v-model="newGroup.name"
              :label="t('products.specGroupName')"
              variant="outlined"
              density="compact"
              class="mb-3"
            />
            <v-autocomplete
              v-model="newGroup.product"
              v-model:search="productSearch"
              :items="products"
              item-title="name"
              item-value="id"
              :label="t('products.specGroupPickProduct')"
              variant="outlined"
              density="compact"
              :loading="loadingProducts"
              return-object
              hide-selected
              :custom-filter="() => true"
              :no-data-text="t('products.inputKeyword')"
              class="mb-3"
              @update:search="onProductSearch"
            />
            <div v-if="newGroup.product" class="text-caption text-medium-emphasis mb-3">
              {{ t('products.specGroupIngredient') }}: {{ newGroup.product.ingredient_name || '—' }}
            </div>
            <v-btn
              color="primary"
              :disabled="!newGroup.name.trim() || !newGroup.product"
              :loading="creating"
              @click="createGroup"
            >
              {{ t('products.specGroupCreate') }}
            </v-btn>
          </v-card>
        </v-expand-transition>

        <v-alert v-if="error" type="error" variant="tonal" class="mb-3">{{ error }}</v-alert>
        <div v-if="!loading && groups.length === 0" class="text-body-2 text-medium-emphasis py-4">
          {{ t('products.specGroupEmpty') }}
        </div>

        <v-card v-for="group in groups" :key="group.id" variant="outlined" class="mb-3">
          <v-card-title class="d-flex align-center text-subtitle-1 py-2">
            {{ group.name }}
            <v-chip size="x-small" class="ms-2" variant="tonal">
              {{ t('products.specGroupMemberCount', { count: group.member_count }) }}
            </v-chip>
            <v-spacer />
            <v-btn
              size="small"
              variant="text"
              prepend-icon="mdi-pencil"
              @click="openEdit(group)"
            >
              {{ t('common.edit') }}
            </v-btn>
            <v-btn
              size="small"
              variant="text"
              prepend-icon="mdi-food-apple-outline"
              @click="openNutrition(group)"
            >
              {{ t('products.specGroupEditNutrition') }}
            </v-btn>
            <v-btn
              size="small"
              variant="text"
              prepend-icon="mdi-scale-balance"
              :disabled="!group.member_count"
              @click="openComparison(group)"
            >
              {{ t('products.specGroupCompare') }}
            </v-btn>
            <v-btn
              size="small"
              variant="text"
              color="error"
              prepend-icon="mdi-delete-outline"
              @click="removeGroup(group)"
            >
              {{ t('common.delete') }}
            </v-btn>
          </v-card-title>
          <v-card-text class="pt-0">
            <div v-if="group.members?.length" class="d-flex flex-wrap ga-2">
              <v-chip
                v-for="member in group.members"
                :key="member.id"
                size="small"
                link
                @click="openProduct(member.id)"
              >
                {{ member.name }}
              </v-chip>
            </div>
            <div v-else class="text-caption text-medium-emphasis">
              {{ t('products.specGroupNoMembers') }}
            </div>
            <div v-if="comparisons[group.id]?.best_product_id" class="text-caption text-success mt-2">
              {{ t('products.specGroupBestValue', {
                name: comparisonMember(group.id, comparisons[group.id].best_product_id)?.name || '',
                price: formatUnitPrice(comparisonMember(group.id, comparisons[group.id].best_product_id)),
                unit: comparisonMember(group.id, comparisons[group.id].best_product_id)?.unit_label || '',
              }) }}
            </div>
          </v-card-text>
        </v-card>
      </v-card-text>
    </v-card>
  </v-dialog>

  <v-dialog v-model="showEdit" max-width="420">
    <v-card>
      <v-card-title class="d-flex align-center pa-4">
        {{ t('products.specGroupEdit') }}
        <v-spacer />
        <v-btn icon="mdi-close" variant="text" size="small" @click="showEdit = false" />
      </v-card-title>
      <v-card-text>
        <v-text-field
          v-model="editName"
          :label="t('products.specGroupName')"
          variant="outlined"
          density="compact"
          @keydown.enter.prevent="saveEdit"
        />
      </v-card-text>
      <v-card-actions class="pa-4 pt-0">
        <v-spacer />
        <v-btn variant="text" @click="showEdit = false">{{ t('common.cancel') }}</v-btn>
        <v-btn color="primary" :disabled="!editName.trim()" :loading="savingEdit" @click="saveEdit">
          {{ t('common.save') }}
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>

  <v-dialog v-model="showComparison" max-width="680">
    <v-card>
      <v-card-title class="d-flex align-center pa-4">
        {{ t('products.specGroupCompare') }}
        <span class="text-caption text-medium-emphasis ms-2">{{ comparison?.group_name }}</span>
        <v-spacer />
        <v-btn icon="mdi-close" variant="text" size="small" @click="showComparison = false" />
      </v-card-title>
      <v-card-text>
        <v-table density="compact">
          <thead>
            <tr>
              <th>{{ t('products.name') }}</th>
              <th class="text-end">{{ t('products.specGroupLatestPrice') }}</th>
              <th class="text-end">{{ t('products.specGroupPackage') }}</th>
              <th class="text-end">{{ t('products.specGroupUnitPrice') }}</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in comparison?.members || []" :key="row.product_id">
              <td>
                {{ row.name }}
                <v-chip v-if="row.is_best" size="x-small" color="success" class="ms-2">
                  {{ t('products.specGroupBest') }}
                </v-chip>
              </td>
              <td class="text-end">{{ row.latest_price != null ? formatMoney(row.latest_price, 'CNY') : '—' }}</td>
              <td class="text-end">
                {{ row.package_amount != null ? `${row.package_amount} ${row.package_unit}` : '—' }}
              </td>
              <td class="text-end">
                <template v-if="row.unit_price != null">
                  {{ formatUnitPrice(row) }} {{ row.unit_label }}
                </template>
                <span v-else class="text-medium-emphasis">{{ t('products.specGroupNoComparablePrice') }}</span>
              </td>
            </tr>
          </tbody>
        </v-table>
      </v-card-text>
    </v-card>
  </v-dialog>

  <EntityDraftNutritionDialog
    v-model="showNutrition"
    v-model:nutrients="draftNutrients"
    v-model:amount="nutritionBasis.amount"
    v-model:unit="nutritionBasis.unit"
    :target="selectedGroup?.name || ''"
    :ingredient-id="selectedGroup?.ingredient_id ?? null"
    :title="t('products.specGroupNutritionTitle')"
    :hint="t('products.specGroupNutritionHint')"
    show-save
    @save="saveNutrition"
  />
</template>

<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRouter } from 'vue-router'
import { api } from '@/api'
import { getErrorMessage } from '@/utils/errorHandler'
import { formatMoney } from '@/utils/currency'
import { useGlobalSnackbar } from '@/composables/useGlobalSnackbar'
import { useConfirmDialog } from '@/composables/useConfirmDialog'
import { useUserUnits } from '@/composables/useUserUnits'
import { buildNutrientDefinitions, orderNutrientDefsDefaultsFirst } from '@/composables/nutrientDefinitions'
import { DEFAULT_NUTRITION_BASIS } from '@/utils/nutritionBasis'
import type { EntityDraftNutrient } from '@/utils/entityDraftPlan'
import EntityDraftNutritionDialog from '@/components/entities/EntityDraftNutritionDialog.vue'

const props = defineProps<{ modelValue: boolean }>()
const emit = defineEmits<{ 'update:modelValue': [value: boolean] }>()

const { t } = useI18n()
const router = useRouter()
const { notify } = useGlobalSnackbar()
const { ask } = useConfirmDialog()
const { energyUnit } = useUserUnits()

const groups = ref<any[]>([])
const loading = ref(false)
const error = ref('')
const creating = ref(false)
const showCreate = ref(false)
const newGroup = ref<{ name: string; product: any | null }>({ name: '', product: null })

const products = ref<any[]>([])
const productSearch = ref('')
const loadingProducts = ref(false)
let productTimer: ReturnType<typeof setTimeout> | null = null

const showNutrition = ref(false)
const selectedGroup = ref<any | null>(null)
const draftNutrients = ref<EntityDraftNutrient[]>([])
const nutritionBasis = ref({ ...DEFAULT_NUTRITION_BASIS })

const comparisons = ref<Record<number, any>>({})
const showComparison = ref(false)
const comparison = ref<any | null>(null)
const showEdit = ref(false)
const editTarget = ref<any | null>(null)
const editName = ref('')
const savingEdit = ref(false)

const defs = computed(() => orderNutrientDefsDefaultsFirst(buildNutrientDefinitions(energyUnit.value)))

async function loadGroups() {
  loading.value = true
  error.value = ''
  try {
    groups.value = (await api.get('/product-spec-groups')) || []
    comparisons.value = {}
    for (const group of groups.value) {
      try {
        comparisons.value[group.id] = await api.get(`/product-spec-groups/${group.id}/value-comparison`)
      } catch {
        // 比价失败不影响组管理
      }
    }
  } catch (e: any) {
    error.value = getErrorMessage(e, t('products.specGroupLoadFailed'))
  } finally {
    loading.value = false
  }
}

async function loadProducts(q = '') {
  loadingProducts.value = true
  try {
    const rows = await api.get('/products/entity', {
      params: { search: q, limit: 20, sort_by: 'created_at' },
    })
    products.value = rows?.items || []
  } catch {
    products.value = []
  } finally {
    loadingProducts.value = false
  }
}

function onProductSearch(value: string) {
  productSearch.value = value || ''
  if (productTimer) clearTimeout(productTimer)
  productTimer = setTimeout(() => loadProducts(productSearch.value), 300)
}

watch(() => newGroup.value.product, (product) => {
  if (product) {
    newGroup.value.name = product.name || ''
  }
})

async function createGroup() {
  if (!newGroup.value.name.trim() || !newGroup.value.product) return
  creating.value = true
  try {
    await api.post('/product-spec-groups', {
      name: newGroup.value.name.trim(),
      ingredient_id: newGroup.value.product.ingredient_id,
      initial_product_id: newGroup.value.product.id,
    })
    showCreate.value = false
    newGroup.value = { name: '', product: null }
    productSearch.value = ''
    await loadGroups()
    notify(t('products.specGroupCreated'), 'success')
  } catch (e: any) {
    notify(getErrorMessage(e, t('products.saveProductFailed')), 'error')
  } finally {
    creating.value = false
  }
}

async function removeGroup(group: any) {
  const ok = await ask({
    title: t('products.specGroupDelete'),
    text: t('products.specGroupDeleteConfirm', { name: group.name }),
    confirmText: t('common.delete'),
    color: 'error',
  })
  if (!ok) return
  try {
    const res = await api.delete(`/product-spec-groups/${group.id}`)
    const pending = res?.status === 'pending' || !!res?.proposal_id
    await loadGroups()
    notify(
      pending ? t('products.proposalSubmitted') : t('products.specGroupDeleted'),
      pending ? 'info' : 'success',
    )
  } catch (e: any) {
    notify(getErrorMessage(e, t('products.saveProductFailed')), 'error')
  }
}

function toDraft(custom: any): EntityDraftNutrient[] {
  const all = custom?.all_nutrients || {}
  const out: EntityDraftNutrient[] = []
  for (const [key, value] of Object.entries(all)) {
    const def = defs.value.find(item => item.key === key) || defs.value.find(item => item.label === key)
    const amount = typeof value === 'object' && value !== null ? (value as any).value : value
    const unit = typeof value === 'object' && value !== null ? (value as any).unit : ''
    out.push({
      key: def?.key || key,
      name: def?.label || key,
      value: amount == null ? null : Number(amount),
      unit: unit || def?.defaultUnit || 'g',
    })
  }
  return out
}

async function openNutrition(group: any) {
  selectedGroup.value = group
  try {
    const data = await api.get(`/product-spec-groups/${group.id}/nutrition`)
    draftNutrients.value = toDraft(data?.custom_nutrition_data)
    const amount = Number(data?.custom_nutrition_data?.reference_amount)
    nutritionBasis.value = {
      amount: amount > 0 ? amount : DEFAULT_NUTRITION_BASIS.amount,
      unit: data?.custom_nutrition_data?.reference_unit || DEFAULT_NUTRITION_BASIS.unit,
    }
  } catch {
    draftNutrients.value = []
    nutritionBasis.value = { ...DEFAULT_NUTRITION_BASIS }
  }
  showNutrition.value = true
}

async function saveNutrition() {
  if (!selectedGroup.value) return
  const all: Record<string, any> = {}
  for (const entry of draftNutrients.value) {
    if (!entry.name.trim() || entry.value == null || Number(entry.value) < 0) continue
    all[entry.key || entry.name] = { value: Number(entry.value), unit: entry.unit || 'g' }
  }
  try {
    const res = await api.put(`/product-spec-groups/${selectedGroup.value.id}/nutrition`, {
      custom_nutrition_data: {
        all_nutrients: all,
        core_nutrients: all,
        reference_amount: nutritionBasis.value.amount,
        reference_unit: nutritionBasis.value.unit,
      },
    })
    showNutrition.value = false
    notify(res?.message || t('products.specGroupNutritionSaved'), res?.status === 'pending' ? 'info' : 'success')
    await loadGroups()
  } catch (e: any) {
    notify(getErrorMessage(e, t('products.saveFailed')), 'error')
  }
}

function openProduct(id: number) {
  emit('update:modelValue', false)
  router.push(`/data/products/${id}`)
}

function openEdit(group: any) {
  editTarget.value = group
  editName.value = group.name || ''
  showEdit.value = true
}

async function saveEdit() {
  if (!editTarget.value || !editName.value.trim()) return
  savingEdit.value = true
  try {
    const res = await api.put(`/product-spec-groups/${editTarget.value.id}`, {
      name: editName.value.trim(),
    })
    const pending = res?.status === 'pending' || !!res?.proposal_id
    showEdit.value = false
    await loadGroups()
    notify(
      pending ? t('products.proposalSubmitted') : t('products.specGroupUpdated'),
      pending ? 'info' : 'success',
    )
  } catch (e: any) {
    notify(getErrorMessage(e, t('products.saveProductFailed')), 'error')
  } finally {
    savingEdit.value = false
  }
}

function close() {
  emit('update:modelValue', false)
}

function comparisonMember(groupId: number, productId: number) {
  return comparisons.value[groupId]?.members?.find((row: any) => row.product_id === productId)
}

function formatUnitPrice(row: any) {
  if (!row || row.unit_price == null) return '—'
  return Number(row.unit_price).toFixed(2)
}

async function openComparison(group: any) {
  try {
    comparison.value = await api.get(`/product-spec-groups/${group.id}/value-comparison`)
    comparisons.value[group.id] = comparison.value
    showComparison.value = true
  } catch (e: any) {
    notify(getErrorMessage(e, t('products.saveFailed')), 'error')
  }
}

watch(() => props.modelValue, (open) => {
  if (open) {
    loadGroups()
    if (products.value.length === 0) loadProducts('')
  }
})
</script>
