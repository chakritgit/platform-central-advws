{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="p-6 bg-slate-50 min-h-screen">
    <div class="max-w-2xl mx-auto">
        <div class="mb-6 flex justify-between items-center">
            <div>
                <h1 class="text-2xl font-bold text-slate-800 notosan">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit.title') }}{% else %}{{ t('sysadmin.tenants.new') }}{% endif %}
                </h1>
                <p class="text-sm text-slate-500 mt-1">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit_subtitle') }}{% else %}{{ t('sysadmin.tenants.create_subtitle') }}{% endif %}
                </p>
            </div>
            <a href="/sysadmin/tenants" class="px-4 py-2 text-slate-600 bg-slate-100 rounded-lg hover:bg-slate-200 transition-colors font-medium">
                {{ t('sysadmin.tenants.back') }}
            </a>
        </div>

        <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
            <form method="POST"
                action="{% if mode == 'edit' %}/sysadmin/tenants/update/{{ tenant['id'] }}{% else %}/sysadmin/tenants/store{% endif %}"
                class="px-6 py-6 space-y-5">

                {% if mode == 'edit' %}
                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.public_id') }}</label>
                    <input type="text" value="{{ tenant['public_id'] }}" readonly
                        class="w-full px-3 py-2 border border-slate-200 rounded-lg bg-slate-50 text-slate-500 font-mono text-sm">
                    <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.tenants.public_id_hint') }}</p>
                </div>
                {% endif %}

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.name') }}</label>
                    <input type="text" id="name" name="name" required
                        value="{% if mode == 'edit' %}{{ tenant['name'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                        placeholder="{{ t('sysadmin.tenants.name_placeholder') }}">
                </div>

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.slug') }}</label>
                    <input type="text" id="slug" name="slug"
                        value="{% if mode == 'edit' %}{{ tenant['slug'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none font-mono text-sm"
                        placeholder="{{ t('sysadmin.tenants.slug_placeholder') }}">
                    <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.tenants.slug_hint') }}</p>
                </div>

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.status') }}</label>
                    <select id="status" name="status"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none">
                        <option value="active" {% if mode == 'edit' and tenant['status'] == 'active' %}selected{% endif %}>{{ t('sysadmin.tenants.status_active') }}</option>
                        <option value="suspended" {% if mode == 'edit' and tenant['status'] == 'suspended' %}selected{% endif %}>{{ t('sysadmin.tenants.status_suspended') }}</option>
                    </select>
                    <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.tenants.status_hint') }}</p>
                </div>

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.plan') }}</label>
                    <input type="text" id="plan" name="plan"
                        value="{% if mode == 'edit' %}{{ tenant['plan'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                        placeholder="{{ t('sysadmin.tenants.plan_placeholder') }}">
                </div>

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.billing_email') }}</label>
                    <input type="email" id="billing_email" name="billing_email"
                        value="{% if mode == 'edit' %}{{ tenant['billing_email'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                        placeholder="{{ t('sysadmin.tenants.billing_email_placeholder') }}">
                </div>

                <div class="pt-4 flex justify-end border-t border-slate-100 mt-6">
                    <button type="submit" class="px-6 py-2 text-white bg-blue-600 rounded-lg hover:bg-blue-700 transition-colors font-medium shadow-sm">
                        {% if mode == 'edit' %}{{ t('common.save') }}{% else %}{{ t('common.create') }}{% endif %}
                    </button>
                </div>
            </form>
        </div>

        {% if mode == 'edit' %}
        {# ---- Satellite system links ---- #}
        <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden mt-6">
            <div class="px-6 py-4 border-b border-slate-200">
                <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.links.title') }}</h2>
                <p class="text-sm text-slate-500 mt-1">{{ t('sysadmin.links.subtitle') }}</p>
            </div>

            {% if links|length > 0 %}
            <div class="overflow-x-auto">
                <table class="w-full text-left text-sm">
                    <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                        <tr>
                            <th class="px-6 py-3">{{ t('sysadmin.links.system') }}</th>
                            <th class="px-6 py-3">{{ t('sysadmin.links.remote_public_id') }}</th>
                            <th class="px-6 py-3">{{ t('sysadmin.links.remote_name') }}</th>
                            <th class="px-6 py-3 text-center">{{ t('sysadmin.links.sync_status') }}</th>
                            <th class="px-6 py-3">{{ t('sysadmin.links.last_synced_at') }}</th>
                            <th class="px-6 py-3 text-right">{{ t('common.actions') }}</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        {% for link in links %}
                        <tr class="hover:bg-slate-50 transition-colors">
                            <td class="px-6 py-3 font-medium text-slate-900">{{ link['system'] }}</td>
                            <td class="px-6 py-3 text-slate-600 font-mono text-xs">{{ link['remote_public_id'] }}</td>
                            <td class="px-6 py-3 text-slate-600">{{ link['remote_name'] }}</td>
                            <td class="px-6 py-3 text-center">
                                {% if link['sync_status'] == 'synced' %}
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800">{{ t('sysadmin.links.status_synced') }}</span>
                                {% elseif link['sync_status'] == 'failed' %}
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800" title="{{ link['last_error'] }}">{{ t('sysadmin.links.status_failed') }}</span>
                                {% elseif link['sync_status'] == 'unlinked' %}
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-slate-100 text-slate-700">{{ t('sysadmin.links.status_unlinked') }}</span>
                                {% else %}
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-800">{{ t('sysadmin.links.status_pending') }}</span>
                                {% endif %}
                            </td>
                            <td class="px-6 py-3 text-slate-500 text-xs">{{ link['last_synced_at'] is not empty ? link['last_synced_at'] : '—' }}</td>
                            <td class="px-6 py-3 text-right whitespace-nowrap">
                                <form action="/sysadmin/tenants/{{ tenant['id'] }}/links/sync/{{ link['id'] }}" method="POST" class="inline">
                                    <button type="submit"
                                        class="text-sky-600 hover:text-sky-800 text-sm font-medium px-2 py-1 rounded hover:bg-sky-50 transition">
                                        <i class="fas fa-sync-alt mr-1"></i>{{ t('sysadmin.links.sync_now') }}
                                    </button>
                                </form>
                                <form action="/sysadmin/tenants/{{ tenant['id'] }}/links/delete/{{ link['id'] }}" method="POST" class="inline"
                                    onsubmit="return confirm('<?= $this->getDI()->get('locale')->t('sysadmin.links.confirm_delete') ?>');">
                                    <button type="submit"
                                        class="text-red-600 hover:text-red-800 text-sm font-medium px-2 py-1 rounded hover:bg-red-50 transition">
                                        <i class="fas fa-trash-alt mr-1"></i>{{ t('common.delete') }}
                                    </button>
                                </form>
                            </td>
                        </tr>
                        {% if link['sync_status'] == 'failed' and link['last_error'] is not empty %}
                        <tr class="bg-red-50">
                            <td colspan="6" class="px-6 py-2 text-xs text-red-700 font-mono">{{ link['last_error'] }}</td>
                        </tr>
                        {% endif %}
                        {% endfor %}
                    </tbody>
                </table>
            </div>
            {% else %}
            <div class="p-8 text-center text-sm text-slate-500">{{ t('sysadmin.links.no_links') }}</div>
            {% endif %}

            {% if availableSystems|length > 0 %}
            <form method="POST" action="/sysadmin/tenants/{{ tenant['id'] }}/links/store"
                class="px-6 py-5 border-t border-slate-200 grid grid-cols-1 md:grid-cols-4 gap-3 items-end">
                <div>
                    <label class="block text-xs font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.links.system') }}</label>
                    <select name="system" required
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white">
                        {% for system in availableSystems %}
                        <option value="{{ system }}">{{ system }}</option>
                        {% endfor %}
                    </select>
                </div>
                <div>
                    <label class="block text-xs font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.links.remote_public_id') }}</label>
                    <input type="text" name="remote_public_id" required maxlength="36"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none font-mono text-sm"
                        placeholder="{{ t('sysadmin.links.remote_public_id_placeholder') }}">
                </div>
                <div>
                    <label class="block text-xs font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.links.remote_name') }}</label>
                    <input type="text" name="remote_name" maxlength="255"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm"
                        placeholder="{{ t('sysadmin.links.remote_name_placeholder') }}">
                </div>
                <div>
                    <button type="submit"
                        class="w-full px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm">
                        <i class="fas fa-link mr-1"></i>{{ t('sysadmin.links.add') }}
                    </button>
                </div>
            </form>
            {% else %}
            <div class="px-6 py-4 border-t border-slate-200 text-xs text-slate-500">
                {{ t('sysadmin.links.all_linked') }}
            </div>
            {% endif %}
        </div>
        {% endif %}
    </div>
</div>

<input type="hidden" id="edit-mode-flag" value="{% if mode == 'edit' %}1{% else %}0{% endif %}">

<script>
    function slugify(text) {
        return text
            .toString()
            .normalize('NFD')
            .replace(/[\u0300-\u036f]/g, '')
            .toLowerCase()
            .trim()
            .replace(/[^\w\s-]/g, '')
            .replace(/[\s_-]+/g, '-')
            .replace(/^-+|-+$/g, '');
    }

    document.addEventListener('DOMContentLoaded', function () {
        const nameInput = document.getElementById('name');
        const slugInput = document.getElementById('slug');
        const isEdit = document.getElementById('edit-mode-flag').value === '1';

        if (nameInput && slugInput && !isEdit) {
            nameInput.addEventListener('input', function () {
                if (!slugInput.dataset.manuallyEdited) {
                    slugInput.value = slugify(this.value);
                }
            });

            slugInput.addEventListener('input', function () {
                if (this.value !== slugify(nameInput.value)) {
                    this.dataset.manuallyEdited = 'true';
                }
                if (this.value === '') {
                    delete this.dataset.manuallyEdited;
                }
            });
        }
    });
</script>
{% endblock %}
