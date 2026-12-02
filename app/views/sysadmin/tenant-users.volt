{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="container mx-auto px-4 lg:px-8 py-8">
    <div class="mb-6 flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-slate-900 notosan">{{ t('sysadmin.tenant_admin_users.title') }}</h1>
            <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.tenant_admin_users.subtitle', ['name': tenant['name']]) }}</p>
        </div>
        <div class="flex items-center gap-2">
            <a href="/sysadmin/tenants" class="px-4 py-2 text-slate-600 bg-slate-100 rounded-lg hover:bg-slate-200 transition-colors font-medium text-sm">
                {{ t('sysadmin.tenants.back') }}
            </a>
            <a href="/sysadmin/tenants/{{ tenant['id'] }}/users/create"
                class="inline-flex items-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm">
                <i class="fas fa-plus"></i>
                {{ t('sysadmin.tenant_admin_users.new') }}
            </a>
        </div>
    </div>

    {% if users|length > 0 %}
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
        <div class="p-4 border-b border-slate-200 flex items-center gap-3">
            <i class="fas fa-search text-slate-400"></i>
            <input type="text" id="userSearch" placeholder="{{ t('sysadmin.tenant_admin_users.search_placeholder') }}"
                class="flex-1 text-sm outline-none bg-transparent text-slate-700 placeholder-slate-400">
        </div>
        <div class="overflow-x-auto">
            <table id="usersTable" class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-6 py-3">{{ t('sysadmin.tenant_admin_users.admin_user') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenant_admin_users.tenant_role') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenant_admin_users.global_role') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenant_admin_users.last_login') }}</th>
                        <th class="px-6 py-3 text-right">{{ t('common.actions') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    {% for u in users %}
                    <tr class="hover:bg-slate-50 transition-colors">
                        <td class="px-6 py-4">
                            <div class="font-medium text-slate-900">{{ u['name'] }}</div>
                            <div class="text-xs text-slate-500">{{ u['email'] }}</div>
                        </td>
                        <td class="px-6 py-4">
                            {% if u['tenant_role'] == 'tenant_admin' %}
                            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800">
                                {{ t('sysadmin.tenant_admin_users.role_tenant_admin') }}
                            </span>
                            {% else %}
                            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-slate-100 text-slate-700">
                                {{ t('sysadmin.tenant_admin_users.role_tenant_member') }}
                            </span>
                            {% endif %}
                        </td>
                        <td class="px-6 py-4 text-slate-600">{{ u['role'] }}</td>
                        <td class="px-6 py-4 text-slate-500 text-xs">{{ u['last_login_display'] }}</td>
                        <td class="px-6 py-4 text-right whitespace-nowrap">
                            <a href="/sysadmin/tenants/{{ tenant['id'] }}/users/edit/{{ u['id'] }}"
                                class="text-blue-600 hover:text-blue-800 text-sm font-medium px-2 py-1 rounded hover:bg-blue-50 transition mr-2">
                                <i class="fas fa-edit mr-1"></i>{{ t('common.edit') }}
                            </a>
                            <form action="/sysadmin/tenants/{{ tenant['id'] }}/users/delete/{{ u['id'] }}" method="POST" class="inline"
                                onsubmit="return confirm('<?= $this->getDI()->get('locale')->t('sysadmin.tenant_admin_users.confirm_delete') ?>');">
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
            <i class="fas fa-users text-slate-400 text-2xl"></i>
        </div>
        <h3 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.tenant_admin_users.no_users') }}</h3>
        <p class="text-sm text-slate-500 mb-4 notosan">{{ t('sysadmin.tenant_admin_users.no_users_desc') }}</p>
        <a href="/sysadmin/tenants/{{ tenant['id'] }}/users/create"
            class="inline-flex items-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm">
            <i class="fas fa-plus"></i>
            {{ t('sysadmin.tenant_admin_users.create_first') }}
        </a>
    </div>
    {% endif %}
</div>

<script>
    document.addEventListener('DOMContentLoaded', function () {
        const searchInput = document.getElementById('userSearch');
        const table = document.getElementById('usersTable');
        if (!searchInput || !table) return;

        const rows = table.querySelectorAll('tbody tr');
        searchInput.addEventListener('keyup', function () {
            const term = this.value.toLowerCase();
            rows.forEach(function (row) {
                const text = row.textContent.toLowerCase();
                row.style.display = text.includes(term) ? '' : 'none';
            });
        });
    });
</script>
{% endblock %}
