{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="p-6 bg-slate-50 min-h-screen">
    <div class="max-w-3xl mx-auto">
        <div class="mb-6 flex justify-between items-center">
            <div>
                <h1 class="text-2xl font-bold text-slate-800 notosan">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit.title') }}{% else %}{{ t('sysadmin.tenants.new') }}{% endif %}
                </h1>
                <p class="text-sm text-slate-500 mt-1">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit_subtitle') }}{% else %}{{ t('sysadmin.tenants.create_subtitle') }}{% endif %}
                </p>
            </div>
            <a href="/sysadmin/tenants" class="px-4 py-2 text-slate-600 bg-white border border-slate-200 rounded-lg hover:bg-slate-100 transition-colors font-medium shadow-sm">
                {{ t('sysadmin.tenants.back') }}
            </a>
        </div>

        <form method="POST"
            action="{% if mode == 'edit' %}/sysadmin/tenants/update/{{ tenant['id'] }}{% else %}/sysadmin/tenants/store{% endif %}"
            class="space-y-6">

            {# ---- Tenant details ---- #}
            <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
                <div class="px-6 py-4 border-b border-slate-100 flex items-center gap-2">
                    <i class="fas fa-building text-slate-400"></i>
                    <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.tenants.details') }}</h2>
                </div>
                <div class="px-6 py-6 grid grid-cols-1 md:grid-cols-2 gap-5">

                    {% if mode == 'edit' %}
                    <div class="md:col-span-2">
                        <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.public_id') }}</label>
                        <div class="flex gap-2">
                            <input type="text" id="tenant-public-id" value="{{ tenant['public_id'] }}" readonly
                                class="w-full px-3 py-2 border border-slate-200 rounded-lg bg-slate-50 text-slate-500 font-mono text-sm">
                            <button type="button" id="copy-public-id" title="{{ t('sysadmin.tenants.copy_public_id') }}"
                                class="shrink-0 px-3 py-2 border border-slate-200 rounded-lg text-slate-500 hover:text-slate-700 hover:bg-slate-50 transition-colors">
                                <i class="fas fa-copy"></i>
                            </button>
                        </div>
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
                            class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none bg-white">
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

                    <div class="md:col-span-2">
                        <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenants.billing_email') }}</label>
                        <input type="email" id="billing_email" name="billing_email"
                            value="{% if mode == 'edit' %}{{ tenant['billing_email'] }}{% endif %}"
                            class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                            placeholder="{{ t('sysadmin.tenants.billing_email_placeholder') }}">
                    </div>
                </div>
            </div>

            {% if mode == 'create' %}
            {# ---- Satellite systems to provision ---- #}
            <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
                <div class="px-6 py-4 border-b border-slate-100 flex items-center gap-2">
                    <i class="fas fa-satellite-dish text-slate-400"></i>
                    <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.links.provision_title') }}</h2>
                </div>
                <div class="px-6 py-5">
                    <p class="text-xs text-slate-500 mb-4">{{ t('sysadmin.links.provision_hint') }}</p>
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                        {% for system in systems %}
                        <div class="system-card border border-slate-200 rounded-lg transition-colors">
                            <label class="flex items-center gap-3 px-4 py-3 cursor-pointer">
                                <input type="checkbox" name="systems[]" value="{{ system }}"
                                    class="link-system-check rounded border-slate-300 text-blue-600 focus:ring-blue-500">
                                <span class="font-mono text-sm font-medium text-slate-800">{{ system }}</span>
                            </label>
                            <div class="system-card-inputs hidden px-4 pb-4 pt-3 border-t border-slate-100 space-y-2">
                                <input type="text" name="link_remote_ids[{{ system }}]" maxlength="64" disabled
                                    class="link-remote-id w-full px-3 py-2 border border-slate-300 rounded-lg font-mono text-xs disabled:bg-slate-50 disabled:text-slate-400 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                                    placeholder="{{ t('sysadmin.links.remote_id_default_hint') }}">
                                <input type="text" name="link_remote_names[{{ system }}]" maxlength="255" disabled
                                    class="link-remote-name w-full px-3 py-2 border border-slate-300 rounded-lg text-xs disabled:bg-slate-50 disabled:text-slate-400 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                                    placeholder="{{ t('sysadmin.links.remote_name_placeholder') }}">
                            </div>
                        </div>
                        {% endfor %}
                    </div>
                </div>
            </div>
            {% endif %}

            {# ---- Action bar ---- #}
            <div class="sticky bottom-4 z-10 bg-white/95 backdrop-blur rounded-xl shadow-lg border border-slate-200 px-6 py-4 flex items-center justify-between">
                <a href="/sysadmin/tenants" class="text-sm font-medium text-slate-500 hover:text-slate-700 transition-colors">
                    {{ t('common.cancel') }}
                </a>
                <button type="submit" class="px-6 py-2.5 text-white bg-blue-600 rounded-lg hover:bg-blue-700 transition-colors font-medium shadow-sm">
                    {% if mode == 'edit' %}<i class="fas fa-save mr-2"></i>{{ t('common.save') }}{% else %}<i class="fas fa-plus mr-2"></i>{{ t('common.create') }}{% endif %}
                </button>
            </div>
        </form>

        {% if mode == 'edit' %}
        {# ---- Satellite system links ---- #}
        <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden mt-6">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center gap-2">
                <i class="fas fa-link text-slate-400"></i>
                <div>
                    <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.links.title') }}</h2>
                    <p class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.links.subtitle') }}</p>
                </div>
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
                            <td class="px-6 py-3 font-medium text-slate-900 font-mono text-xs">{{ link['system'] }}</td>
                            <td class="px-6 py-3 text-slate-600 font-mono text-xs">{{ link['remote_public_id'] }}</td>
                            <td class="px-6 py-3 text-slate-600">{{ link['remote_name'] }}</td>
                            <td class="px-6 py-3 text-center">
                                {% if link['sync_status'] == 'synced' %}
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800"><i class="fas fa-check-circle"></i>{{ t('sysadmin.links.status_synced') }}</span>
                                {% elseif link['sync_status'] == 'failed' %}
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800" title="{{ link['last_error'] }}"><i class="fas fa-times-circle"></i>{{ t('sysadmin.links.status_failed') }}</span>
                                {% elseif link['sync_status'] == 'metadata' %}
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-indigo-100 text-indigo-800"><i class="fas fa-database"></i>{{ t('sysadmin.links.status_metadata') }}</span>
                                {% elseif link['sync_status'] == 'unlinked' %}
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-slate-100 text-slate-700"><i class="fas fa-unlink"></i>{{ t('sysadmin.links.status_unlinked') }}</span>
                                {% else %}
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-800"><i class="fas fa-clock"></i>{{ t('sysadmin.links.status_pending') }}</span>
                                {% endif %}
                            </td>
                            <td class="px-6 py-3 text-slate-500 text-xs whitespace-nowrap">{{ link['last_synced_at'] is not empty ? link['last_synced_at'] : '—' }}</td>
                            <td class="px-6 py-3 text-right whitespace-nowrap">
                                {% if link['sync_status'] != 'metadata' %}
                                <form action="/sysadmin/tenants/{{ tenant['id'] }}/links/sync/{{ link['id'] }}" method="POST" class="inline">
                                    <button type="submit"
                                        class="text-sky-600 hover:text-sky-800 text-sm font-medium px-2 py-1 rounded hover:bg-sky-50 transition">
                                        <i class="fas fa-sync-alt mr-1"></i>{{ t('sysadmin.links.sync_now') }}
                                    </button>
                                </form>
                                {% endif %}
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
            <div class="p-8 text-center">
                <i class="fas fa-satellite-dish text-slate-300 text-3xl mb-3"></i>
                <p class="text-sm text-slate-500">{{ t('sysadmin.links.no_links') }}</p>
            </div>
            {% endif %}

            {% if availableSystems|length > 0 %}
            <form method="POST" action="/sysadmin/tenants/{{ tenant['id'] }}/links/store"
                class="px-6 py-5 border-t border-slate-100 bg-slate-50/60 grid grid-cols-1 md:grid-cols-4 gap-3 items-end">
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
                    <input type="text" name="remote_public_id" maxlength="64"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none font-mono text-sm"
                        placeholder="{{ t('sysadmin.links.remote_id_default_hint') }}">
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
            <div class="px-6 py-4 border-t border-slate-100 text-xs text-slate-500">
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

        // Expand a system card's inputs while it is ticked.
        document.querySelectorAll('.link-system-check').forEach(function (cb) {
            const card = cb.closest('.system-card');
            const inputs = card.querySelector('.system-card-inputs');
            const toggle = function () {
                inputs.classList.toggle('hidden', !cb.checked);
                card.classList.toggle('border-blue-400', cb.checked);
                card.classList.toggle('ring-1', cb.checked);
                card.classList.toggle('ring-blue-200', cb.checked);
                card.classList.toggle('bg-blue-50', cb.checked);
                inputs.querySelectorAll('input').forEach(function (el) { el.disabled = !cb.checked; });
            };
            cb.addEventListener('change', toggle);
            toggle();
        });

        // Copy tenant public_id to clipboard.
        const copyBtn = document.getElementById('copy-public-id');
        if (copyBtn) {
            copyBtn.addEventListener('click', function () {
                const input = document.getElementById('tenant-public-id');
                navigator.clipboard.writeText(input.value).then(function () {
                    const icon = copyBtn.querySelector('i');
                    icon.className = 'fas fa-check text-green-600';
                    setTimeout(function () { icon.className = 'fas fa-copy'; }, 1500);
                });
            });
        }
    });
</script>
{% endblock %}
