{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="p-6 bg-slate-50 min-h-screen">
    <div class="max-w-2xl mx-auto">
        <div class="mb-6 flex justify-between items-center">
            <div>
                <h1 class="text-2xl font-bold text-slate-800 notosan">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenant_admin_users.edit.title') }}{% else %}{{ t('sysadmin.tenant_admin_users.new') }}{% endif %}
                </h1>
                <p class="text-sm text-slate-500 mt-1">
                    {% if mode == 'edit' %}{{ t('sysadmin.tenant_admin_users.edit_subtitle') }}{% else %}{{ t('sysadmin.tenant_admin_users.create_subtitle') }}{% endif %}
                </p>
            </div>
            <a href="/sysadmin/tenants/{{ tenant['id'] }}/users" class="px-4 py-2 text-slate-600 bg-slate-100 rounded-lg hover:bg-slate-200 transition-colors font-medium">
                {{ t('sysadmin.tenant_admin_users.back') }}
            </a>
        </div>

        <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
            <form method="POST"
                action="{% if mode == 'edit' %}/sysadmin/tenants/{{ tenant['id'] }}/users/update/{{ adminUser['id'] }}{% else %}/sysadmin/tenants/{{ tenant['id'] }}/users/store{% endif %}"
                class="px-6 py-6 space-y-5">

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('common.name') }}</label>
                    <input type="text" name="name" required
                        value="{% if mode == 'edit' %}{{ adminUser['name'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none">
                </div>

                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('auth.email') }}</label>
                    <input type="email" name="email" required
                        value="{% if mode == 'edit' %}{{ adminUser['email'] }}{% endif %}"
                        class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none">
                    {% if mode == 'create' %}
                    <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.tenant_admin_users.email_hint') }}</p>
                    {% endif %}
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-5">
                    <div>
                        <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenant_admin_users.global_role') }}</label>
                        <select name="global_role" required
                            class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none bg-white">
                            <option value="Super Admin" {% if mode == 'edit' and adminUser['role'] == 'Super Admin' %}selected{% endif %}>Super Admin</option>
                            <option value="Admin" {% if mode == 'edit' and adminUser['role'] == 'Admin' %}selected{% endif %}>Admin</option>
                            <option value="Member" {% if mode == 'edit' and adminUser['role'] == 'Member' %}selected{% endif %}>Member</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-sm font-medium text-slate-700 mb-1 notosan">{{ t('sysadmin.tenant_admin_users.tenant_role') }}</label>
                        <select name="tenant_role" required
                            class="w-full px-3 py-2 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none bg-white">
                            <option value="tenant_admin" {% if mode == 'edit' and tenantRole == 'tenant_admin' %}selected{% endif %}>{{ t('sysadmin.tenant_admin_users.role_tenant_admin') }}</option>
                            <option value="tenant_member" {% if mode == 'edit' and tenantRole == 'tenant_member' %}selected{% endif %}>{{ t('sysadmin.tenant_admin_users.role_tenant_member') }}</option>
                        </select>
                    </div>
                </div>

                {% if companies|length > 0 %}
                <div class="pt-4 border-t border-slate-100 mt-6">
                    <h3 class="text-sm font-semibold text-slate-800 mb-1 notosan">{{ t('sysadmin.tenant_admin_users.company_access') }}</h3>
                    <p class="text-xs text-slate-500 mb-4">{{ t('sysadmin.tenant_admin_users.company_access_hint') }}</p>
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-2">
                        {% for company in companies %}
                        <label class="flex items-center gap-2 text-sm text-slate-700">
                            <input type="checkbox" name="company_ids[]" value="{{ company['id'] }}"
                                {% if company['id'] in selectedCompanyIds %}checked{% endif %}
                                class="w-4 h-4 text-blue-600 border-slate-300 rounded focus:ring-blue-500">
                            {{ company['name'] }}
                        </label>
                        {% endfor %}
                    </div>
                </div>
                {% else %}
                <p class="text-xs text-slate-500">{{ t('sysadmin.tenant_admin_users.no_companies') }}</p>
                {% endif %}

                <div class="pt-4 flex justify-end border-t border-slate-100 mt-6">
                    <button type="submit" class="px-6 py-2 text-white bg-blue-600 rounded-lg hover:bg-blue-700 transition-colors font-medium shadow-sm">
                        {% if mode == 'edit' %}{{ t('common.save') }}{% else %}{{ t('common.create') }}{% endif %}
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>
{% endblock %}
