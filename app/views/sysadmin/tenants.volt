{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="container mx-auto px-4 lg:px-8 py-8">
    <div class="mb-6 flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-slate-900 notosan">{{ t('sysadmin.tenants.title') }}</h1>
            <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.tenants.subtitle') }}</p>
        </div>
        <div class="flex items-center gap-2">
            <button type="button" id="reconcileBtn"
                class="inline-flex items-center gap-2 px-4 py-2 bg-white border border-slate-200 text-slate-700 rounded-lg hover:bg-slate-100 transition-colors font-medium text-sm shadow-sm">
                <i class="fas fa-sync-alt"></i>
                {{ t('sysadmin.reconcile.button') }}
            </button>
            <a href="/sysadmin/tenants/create"
                class="inline-flex items-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm">
                <i class="fas fa-plus"></i>
                {{ t('sysadmin.tenants.new') }}
            </a>
        </div>
    </div>

    {% if tenants|length > 0 %}
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
        <div class="p-4 border-b border-slate-200 flex items-center gap-3">
            <i class="fas fa-search text-slate-400"></i>
            <input type="text" id="tenantSearch" placeholder="{{ t('sysadmin.tenants.search_placeholder') }}"
                class="flex-1 text-sm outline-none bg-transparent text-slate-700 placeholder-slate-400">
        </div>
        <div class="overflow-x-auto">
            <table id="tenantsTable" class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-6 py-3">{{ t('sysadmin.tenants.name') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenants.slug') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenants.public_id') }}</th>
                        <th class="px-6 py-3 text-center">{{ t('common.status') }}</th>
                        <th class="px-6 py-3 text-center">{{ t('sysadmin.tenants.companies') }}</th>
                        <th class="px-6 py-3 text-center">{{ t('sysadmin.tenants.users') }}</th>
                        <th class="px-6 py-3 text-center">{{ t('sysadmin.tenants.links') }}</th>
                        <th class="px-6 py-3 text-right">{{ t('common.actions') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    {% for tenant in tenants %}
                    <tr class="hover:bg-slate-50 transition-colors">
                        <td class="px-6 py-4 font-medium text-slate-900">{{ tenant['name'] }}</td>
                        <td class="px-6 py-4 text-slate-600 font-mono text-xs">{{ tenant['slug'] }}</td>
                        <td class="px-6 py-4 text-slate-500 font-mono text-xs">{{ tenant['public_id'] }}</td>
                        <td class="px-6 py-4 text-center">
                            {% if tenant['status'] == 'active' %}
                            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800">
                                {{ t('sysadmin.tenants.status_active') }}
                            </span>
                            {% else %}
                            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800">
                                {{ t('sysadmin.tenants.status_suspended') }}
                            </span>
                            {% endif %}
                        </td>
                        <td class="px-6 py-4 text-center text-slate-600">{{ tenant['companies_count'] }}</td>
                        <td class="px-6 py-4 text-center text-slate-600">{{ tenant['users_count'] }}</td>
                        <td class="px-6 py-4 text-center text-slate-600">{{ tenant['links_count'] }}</td>
                        <td class="px-6 py-4 text-right whitespace-nowrap">
                            <a href="/sysadmin/tenants/{{ tenant['id'] }}/users" title="{{ t('sysadmin.tenants.manage_users') }}"
                                class="text-slate-600 hover:text-slate-800 text-sm font-medium px-2 py-1 rounded hover:bg-slate-100 transition mr-2">
                                <i class="fas fa-users mr-1"></i>{{ t('sysadmin.tenants.users') }}
                            </a>
                            <a href="/sysadmin/tenants/edit/{{ tenant['id'] }}"
                                class="text-blue-600 hover:text-blue-800 text-sm font-medium px-2 py-1 rounded hover:bg-blue-50 transition mr-2">
                                <i class="fas fa-edit mr-1"></i>{{ t('common.edit') }}
                            </a>
                            <form action="/sysadmin/tenants/delete/{{ tenant['id'] }}" method="POST" class="inline"
                                onsubmit="return confirm('<?= $this->getDI()->get('locale')->t('sysadmin.tenants.confirm_delete') ?>');">
                                <button type="submit"
                                    class="text-red-600 hover:text-red-800 text-sm font-medium px-2 py-1 rounded hover:bg-red-50 transition">
                                    <i class="fas fa-trash-alt mr-1"></i>{{ t('common.delete') }}
                                </button>
                            </form>
                        </td>
                    </tr>
                    {% endfor %}
                </tbody>
            </table>
        </div>
    </div>
    {% else %}
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-12 text-center">
        <div class="w-16 h-16 rounded-full bg-slate-100 flex items-center justify-center mx-auto mb-4">
            <i class="fas fa-sitemap text-slate-400 text-2xl"></i>
        </div>
        <h3 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.tenants.no_tenants') }}</h3>
        <p class="text-sm text-slate-500 mb-4 notosan">{{ t('sysadmin.tenants.no_tenants_desc') }}</p>
        <a href="/sysadmin/tenants/create"
            class="inline-flex items-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm">
            <i class="fas fa-plus"></i>
            {{ t('sysadmin.tenants.create_first') }}
        </a>
    </div>
    {% endif %}
</div>

{# ---- Reconcile modal ---- #}
<div id="reconcileModal" class="hidden fixed inset-0 z-50 flex items-center justify-center p-4">
    <div class="absolute inset-0 bg-slate-900/50" id="reconcileBackdrop"></div>
    <div class="relative bg-white rounded-xl shadow-xl border border-slate-200 w-full max-w-2xl overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
            <h2 class="text-base font-semibold text-slate-900 notosan flex items-center gap-2">
                <i class="fas fa-sync-alt text-slate-400"></i>{{ t('sysadmin.reconcile.title') }}
            </h2>
            <button type="button" id="reconcileClose" class="text-slate-400 hover:text-slate-600 transition-colors">
                <i class="fas fa-times"></i>
            </button>
        </div>
        <div class="px-6 py-5">
            <div id="reconcileSpinner" class="hidden flex items-center gap-3 text-sm text-slate-500">
                <i class="fas fa-circle-notch fa-spin text-blue-500"></i>
                {{ t('sysadmin.reconcile.running') }}
            </div>
            <pre id="reconcileOutput" class="whitespace-pre-wrap font-mono text-xs text-slate-700 bg-slate-50 border border-slate-200 rounded-lg p-4 max-h-96 overflow-y-auto"></pre>
        </div>
        <div class="px-6 py-4 border-t border-slate-100 flex justify-end">
            <button type="button" id="reconcileCloseBtn"
                class="px-4 py-2 text-slate-600 bg-slate-100 rounded-lg hover:bg-slate-200 transition-colors font-medium text-sm">
                {{ t('common.close') }}
            </button>
        </div>
    </div>
</div>

<script>
    const reconcileI18n = {
        synced: '{{ t('sysadmin.reconcile.synced') }}',
        failed: '{{ t('sysadmin.reconcile.failed') }}',
        errorLine: '{{ t('sysadmin.reconcile.error_line') }}',
        orphans: '{{ t('sysadmin.reconcile.orphans') }}',
        requestFailed: '{{ t('sysadmin.reconcile.request_failed') }}'
    };

    document.addEventListener('DOMContentLoaded', function () {
        const searchInput = document.getElementById('tenantSearch');
        const table = document.getElementById('tenantsTable');
        if (!searchInput || !table) return;

        const rows = table.querySelectorAll('tbody tr');
        searchInput.addEventListener('keyup', function () {
            const term = this.value.toLowerCase();
            rows.forEach(function (row) {
                const text = row.textContent.toLowerCase();
                row.style.display = text.includes(term) ? '' : 'none';
            });
        });

        // ---- Reconcile modal ----
        const modal = document.getElementById('reconcileModal');
        const spinner = document.getElementById('reconcileSpinner');
        const output = document.getElementById('reconcileOutput');
        const btn = document.getElementById('reconcileBtn');

        const fmt = function (tpl, map) {
            return tpl.replace(/%(\w+)%/g, function (_, k) { return map[k] !== undefined ? map[k] : _; });
        };

        const openModal = function () { modal.classList.remove('hidden'); };
        const closeModal = function () { modal.classList.add('hidden'); };

        document.getElementById('reconcileClose').addEventListener('click', closeModal);
        document.getElementById('reconcileCloseBtn').addEventListener('click', closeModal);
        document.getElementById('reconcileBackdrop').addEventListener('click', closeModal);

        btn.addEventListener('click', function () {
            openModal();
            output.textContent = '';
            spinner.classList.remove('hidden');
            spinner.classList.add('flex');
            btn.disabled = true;

            fetch('/sysadmin/tenants/reconcile', { method: 'POST' })
                .then(function (res) { return res.json(); })
                .then(function (json) {
                    const d = json.data || {};
                    const lines = [
                        fmt(reconcileI18n.synced, { n: d.synced || 0 }),
                        fmt(reconcileI18n.failed, { n: d.failed || 0 })
                    ];
                    (d.errors || []).forEach(function (e) {
                        lines.push('  ' + fmt(reconcileI18n.errorLine, { error: e }));
                    });
                    Object.keys(d.orphans || {}).forEach(function (system) {
                        lines.push(fmt(reconcileI18n.orphans, { system: system, ids: d.orphans[system].join(', ') }));
                    });
                    output.textContent = lines.join('\n');
                })
                .catch(function () {
                    output.textContent = reconcileI18n.requestFailed;
                })
                .finally(function () {
                    spinner.classList.add('hidden');
                    spinner.classList.remove('flex');
                    btn.disabled = false;
                });
        });
    });
</script>
{% endblock %}
