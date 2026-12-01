{% extends 'layouts/admin.volt' %}

{% block content %}
<div class="container mx-auto px-4 lg:px-8 py-8 max-w-5xl">
    <div class="mb-8">
        <h1 class="text-2xl font-bold text-slate-900 notosan">{{ t('help_center.title') }}</h1>
        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('help_center.subtitle') }}</p>
    </div>

    <!-- Getting Started -->
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-8">
        <h2 class="text-lg font-semibold text-slate-900 mb-3 notosan">{{ t('help_center.getting_started') }}</h2>
        <p class="text-sm text-slate-600 notosan">{{ t('help_center.getting_started_body') }}</p>
    </div>

    <!-- Admin Guide — Detailed guides for Features & Settings -->
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-8">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('help_center.admin_guide') }}</h2>
        <p class="text-sm text-slate-500 mb-5 notosan">{{ t('help_center.admin_guide_subtitle') }}</p>

        <!-- Features section -->
        <h3 class="text-sm font-semibold text-slate-700 uppercase tracking-wide mb-3 notosan">{{ t('help_center.guide_features') }}</h3>
        <div class="space-y-2 mb-6">
            {% set features = [
                {'icon': 'fa-building', 'title': 'help_center.guide.companies_title', 'desc': 'help_center.guide.companies_desc', 'options': [
                    {'label': 'help_center.guide.companies_opt_name_label', 'desc': 'help_center.guide.companies_opt_name_desc'},
                    {'label': 'help_center.guide.companies_opt_slug_label', 'desc': 'help_center.guide.companies_opt_slug_desc'},
                    {'label': 'help_center.guide.companies_opt_status_label', 'desc': 'help_center.guide.companies_opt_status_desc'},
                    {'label': 'help_center.guide.companies_opt_custom_label', 'desc': 'help_center.guide.companies_opt_custom_desc'}
                ], 'info': 'help_center.guide.companies_info', 'warning': 'help_center.guide.companies_warning', 'steps': [
                    'help_center.guide.companies_step1',
                    'help_center.guide.companies_step2',
                    'help_center.guide.companies_step3',
                    'help_center.guide.companies_step4'
                ]}
            ] %}
            {% for guide in features %}
            <details class="group border border-slate-200 rounded-lg overflow-hidden notosan">
                <summary class="flex items-center gap-3 px-4 py-3 cursor-pointer hover:bg-slate-50 transition-colors list-none">
                    <i class="fas {{ guide['icon'] }} w-5 text-center text-slate-500"></i>
                    <div class="flex-1 min-w-0">
                        <p class="text-sm font-semibold text-slate-900">{{ t(guide['title']) }}</p>
                        <p class="text-xs text-slate-500">{{ t(guide['desc']) }}</p>
                    </div>
                    <i class="fas fa-chevron-down text-xs text-slate-400 transition-transform group-open:rotate-180"></i>
                </summary>
                <div class="px-4 pb-4 pt-3 border-t border-slate-100 space-y-4">
                    <!-- 1. Brief Description -->
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-1">{{ t('help_center.guide_description') }}</p>
                        <p class="text-sm text-slate-600">{{ t(guide['desc']) }}</p>
                    </div>
                    <!-- 2. Options -->
                    {% if guide['options'] is defined and guide['options']|length > 0 %}
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">{{ t('help_center.guide_options') }}</p>
                        <div class="space-y-2">
                            {% for opt in guide['options'] %}
                            <div class="flex gap-3 text-sm">
                                <i class="fas fa-circle-dot text-blue-400 text-xs mt-1.5 flex-shrink-0"></i>
                                <div>
                                    <span class="font-medium text-slate-700">{{ t(opt['label']) }}</span>
                                    <span class="text-slate-500"> — {{ t(opt['desc']) }}</span>
                                </div>
                            </div>
                            {% endfor %}
                        </div>
                    </div>
                    {% endif %}
                    <!-- 3. Info Card (examples) -->
                    {% if guide['info'] is defined and guide['info'] != '' %}
                    <div class="flex gap-3 bg-blue-50 border border-blue-200 rounded-lg p-3">
                        <i class="fas fa-lightbulb text-blue-500 flex-shrink-0 mt-0.5"></i>
                        <div>
                            <p class="text-xs font-semibold text-blue-700 uppercase tracking-wide mb-1">{{ t('help_center.guide_info_title') }}</p>
                            <p class="text-sm text-blue-800">{{ t(guide['info']) }}</p>
                        </div>
                    </div>
                    {% endif %}
                    <!-- 4. Warning Card (warnings & best practices) -->
                    {% if guide['warning'] is defined and guide['warning'] != '' %}
                    <div class="flex gap-3 bg-amber-50 border border-amber-200 rounded-lg p-3">
                        <i class="fas fa-triangle-exclamation text-amber-500 flex-shrink-0 mt-0.5"></i>
                        <div>
                            <p class="text-xs font-semibold text-amber-700 uppercase tracking-wide mb-1">{{ t('help_center.guide_warning_title') }}</p>
                            <p class="text-sm text-amber-800">{{ t(guide['warning']) }}</p>
                        </div>
                    </div>
                    {% endif %}
                    <!-- 5. How-to Steps -->
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">{{ t('help_center.guide_steps') }}</p>
                        <ol class="space-y-2">
                            {% for step in guide['steps'] %}
                            <li class="flex gap-3 text-sm text-slate-600">
                                <span class="flex-shrink-0 w-5 h-5 rounded-full bg-blue-100 text-blue-700 text-xs font-bold flex items-center justify-center">{{ loop.index }}</span>
                                <span class="pt-0.5">{{ t(step) }}</span>
                            </li>
                            {% endfor %}
                        </ol>
                    </div>
                </div>
            </details>
            {% endfor %}
        </div>

        <!-- Settings section -->
        <h3 class="text-sm font-semibold text-slate-700 uppercase tracking-wide mb-3 notosan">{{ t('help_center.guide_settings') }}</h3>
        <div class="space-y-2 mb-6">
            {% set settingsGuides = [
                {'icon': 'fa-building', 'title': 'help_center.guide.company_settings_title', 'desc': 'help_center.guide.company_settings_desc', 'options': [
                    {'label': 'help_center.guide.company_settings_opt_name_label', 'desc': 'help_center.guide.company_settings_opt_name_desc'},
                    {'label': 'help_center.guide.company_settings_opt_slug_label', 'desc': 'help_center.guide.company_settings_opt_slug_desc'},
                    {'label': 'help_center.guide.company_settings_opt_status_label', 'desc': 'help_center.guide.company_settings_opt_status_desc'}
                ], 'info': '', 'warning': 'help_center.guide.company_settings_warning', 'steps': [
                    'help_center.guide.company_settings_step1',
                    'help_center.guide.company_settings_step2'
                ]},
                {'icon': 'fa-shield-halved', 'title': 'help_center.guide.iam_title', 'desc': 'help_center.guide.iam_desc', 'options': [
                    {'label': 'help_center.guide.iam_opt_name_label', 'desc': 'help_center.guide.iam_opt_name_desc'},
                    {'label': 'help_center.guide.iam_opt_email_label', 'desc': 'help_center.guide.iam_opt_email_desc'},
                    {'label': 'help_center.guide.iam_opt_role_label', 'desc': 'help_center.guide.iam_opt_role_desc'},
                    {'label': 'help_center.guide.iam_opt_companies_label', 'desc': 'help_center.guide.iam_opt_companies_desc'}
                ], 'info': 'help_center.guide.iam_info', 'warning': 'help_center.guide.iam_warning', 'steps': [
                    'help_center.guide.iam_step1',
                    'help_center.guide.iam_step2',
                    'help_center.guide.iam_step3',
                    'help_center.guide.iam_step4'
                ]},
                {'icon': 'fa-sitemap', 'title': 'help_center.guide.custom_attributes_title', 'desc': 'help_center.guide.custom_attributes_desc', 'options': [
                    {'label': 'help_center.guide.custom_attributes_opt_name_label', 'desc': 'help_center.guide.custom_attributes_opt_name_desc'},
                    {'label': 'help_center.guide.custom_attributes_opt_entity_label', 'desc': 'help_center.guide.custom_attributes_opt_entity_desc'},
                    {'label': 'help_center.guide.custom_attributes_opt_type_label', 'desc': 'help_center.guide.custom_attributes_opt_type_desc'},
                    {'label': 'help_center.guide.custom_attributes_opt_required_label', 'desc': 'help_center.guide.custom_attributes_opt_required_desc'},
                    {'label': 'help_center.guide.custom_attributes_opt_list_label', 'desc': 'help_center.guide.custom_attributes_opt_list_desc'},
                    {'label': 'help_center.guide.custom_attributes_opt_dashboard_label', 'desc': 'help_center.guide.custom_attributes_opt_dashboard_desc'}
                ], 'info': 'help_center.guide.custom_attributes_info', 'warning': 'help_center.guide.custom_attributes_warning', 'steps': [
                    'help_center.guide.custom_attributes_step1',
                    'help_center.guide.custom_attributes_step2',
                    'help_center.guide.custom_attributes_step3'
                ]},
                {'icon': 'fa-language', 'title': 'help_center.guide.localization_title', 'desc': 'help_center.guide.localization_desc', 'options': [
                    {'label': 'help_center.guide.localization_opt_languages_label', 'desc': 'help_center.guide.localization_opt_languages_desc'},
                    {'label': 'help_center.guide.localization_opt_switching_label', 'desc': 'help_center.guide.localization_opt_switching_desc'},
                    {'label': 'help_center.guide.localization_opt_translations_label', 'desc': 'help_center.guide.localization_opt_translations_desc'}
                ], 'info': '', 'warning': 'help_center.guide.localization_warning', 'steps': [
                    'help_center.guide.localization_step1',
                    'help_center.guide.localization_step2',
                    'help_center.guide.localization_step3'
                ]},
                {'icon': 'fa-clipboard-list', 'title': 'help_center.guide.audit_log_title', 'desc': 'help_center.guide.audit_log_desc', 'options': [
                    {'label': 'help_center.guide.audit_log_opt_activity_label', 'desc': 'help_center.guide.audit_log_opt_activity_desc'},
                    {'label': 'help_center.guide.audit_log_opt_actor_label', 'desc': 'help_center.guide.audit_log_opt_actor_desc'},
                    {'label': 'help_center.guide.audit_log_opt_timestamp_label', 'desc': 'help_center.guide.audit_log_opt_timestamp_desc'}
                ], 'info': '', 'warning': 'help_center.guide.audit_log_warning', 'steps': [
                    'help_center.guide.audit_log_step1',
                    'help_center.guide.audit_log_step2'
                ]}
            ] %}
            {% for guide in settingsGuides %}
            <details class="group border border-slate-200 rounded-lg overflow-hidden notosan">
                <summary class="flex items-center gap-3 px-4 py-3 cursor-pointer hover:bg-slate-50 transition-colors list-none">
                    <i class="fas {{ guide['icon'] }} w-5 text-center text-slate-500"></i>
                    <div class="flex-1 min-w-0">
                        <p class="text-sm font-semibold text-slate-900">{{ t(guide['title']) }}</p>
                        <p class="text-xs text-slate-500">{{ t(guide['desc']) }}</p>
                    </div>
                    <i class="fas fa-chevron-down text-xs text-slate-400 transition-transform group-open:rotate-180"></i>
                </summary>
                <div class="px-4 pb-4 pt-3 border-t border-slate-100 space-y-4">
                    <!-- 1. Brief Description -->
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-1">{{ t('help_center.guide_description') }}</p>
                        <p class="text-sm text-slate-600">{{ t(guide['desc']) }}</p>
                    </div>
                    <!-- 2. Options -->
                    {% if guide['options'] is defined and guide['options']|length > 0 %}
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">{{ t('help_center.guide_options') }}</p>
                        <div class="space-y-2">
                            {% for opt in guide['options'] %}
                            <div class="flex gap-3 text-sm">
                                <i class="fas fa-circle-dot text-blue-400 text-xs mt-1.5 flex-shrink-0"></i>
                                <div>
                                    <span class="font-medium text-slate-700">{{ t(opt['label']) }}</span>
                                    <span class="text-slate-500"> — {{ t(opt['desc']) }}</span>
                                </div>
                            </div>
                            {% endfor %}
                        </div>
                    </div>
                    {% endif %}
                    <!-- 3. Info Card (examples) -->
                    {% if guide['info'] is defined and guide['info'] != '' %}
                    <div class="flex gap-3 bg-blue-50 border border-blue-200 rounded-lg p-3">
                        <i class="fas fa-lightbulb text-blue-500 flex-shrink-0 mt-0.5"></i>
                        <div>
                            <p class="text-xs font-semibold text-blue-700 uppercase tracking-wide mb-1">{{ t('help_center.guide_info_title') }}</p>
                            <p class="text-sm text-blue-800">{{ t(guide['info']) }}</p>
                        </div>
                    </div>
                    {% endif %}
                    <!-- 4. Warning Card (warnings & best practices) -->
                    {% if guide['warning'] is defined and guide['warning'] != '' %}
                    <div class="flex gap-3 bg-amber-50 border border-amber-200 rounded-lg p-3">
                        <i class="fas fa-triangle-exclamation text-amber-500 flex-shrink-0 mt-0.5"></i>
                        <div>
                            <p class="text-xs font-semibold text-amber-700 uppercase tracking-wide mb-1">{{ t('help_center.guide_warning_title') }}</p>
                            <p class="text-sm text-amber-800">{{ t(guide['warning']) }}</p>
                        </div>
                    </div>
                    {% endif %}
                    <!-- 5. How-to Steps -->
                    <div>
                        <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">{{ t('help_center.guide_steps') }}</p>
                        <ol class="space-y-2">
                            {% for step in guide['steps'] %}
                            <li class="flex gap-3 text-sm text-slate-600">
                                <span class="flex-shrink-0 w-5 h-5 rounded-full bg-blue-100 text-blue-700 text-xs font-bold flex items-center justify-center">{{ loop.index }}</span>
                                <span class="pt-0.5">{{ t(step) }}</span>
                            </li>
                            {% endfor %}
                        </ol>
                    </div>
                </div>
            </details>
            {% endfor %}
        </div>
    </div>

    <!-- Role & Permissions Reference -->
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-8">
        <h2 class="text-lg font-semibold text-slate-900 mb-4 notosan">{{ t('help_center.roles_title') }}</h2>
        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-4 py-3 notosan">{{ t('help_center.role') }}</th>
                        <th class="px-4 py-3 notosan">{{ t('help_center.capabilities') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    <tr>
                        <td class="px-4 py-3 font-medium text-slate-900 notosan">{{ t('help_center.role_super_admin') }}</td>
                        <td class="px-4 py-3 text-slate-600 notosan">{{ t('help_center.role_super_admin_desc') }}</td>
                    </tr>
                    <tr>
                        <td class="px-4 py-3 font-medium text-slate-900 notosan">{{ t('help_center.role_admin') }}</td>
                        <td class="px-4 py-3 text-slate-600 notosan">{{ t('help_center.role_admin_desc') }}</td>
                    </tr>
                    <tr>
                        <td class="px-4 py-3 font-medium text-slate-900 notosan">{{ t('help_center.role_member') }}</td>
                        <td class="px-4 py-3 text-slate-600 notosan">{{ t('help_center.role_member_desc') }}</td>
                    </tr>
                </tbody>
            </table>
        </div>
    </div>

    <!-- Support -->
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
        <h2 class="text-lg font-semibold text-slate-900 mb-3 notosan">{{ t('help_center.support_title') }}</h2>
        <p class="text-sm text-slate-600 notosan">{{ t('help_center.support_body') }}</p>
    </div>
</div>
{% endblock %}
