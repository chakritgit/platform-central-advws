a:3:{i:0;s:10772:"<!DOCTYPE html>
<html lang="<?= (empty($htmlLang) ? ('th') : ($htmlLang)) ?>" dir="<?= (empty($htmlDir) ? ('ltr') : ($htmlDir)) ?>">

<head>
    <meta charset="UTF-8" />
    <meta name="description" content="<?= $config->appDescription ?>">
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title><?= $title . ' - ' . $config->appName ?></title>
    <link rel="stylesheet" href="/css/main.css" />
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Noto+Sans+Thai:wght@400..800&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/7.0.0/css/all.min.css" integrity="sha512-DxV+EoADOkOygM4IR9yXP8Sb2qwgidEmeqAEmDKIOfPRQZOWbXCzLC6vjbZyy0vPisbH2SyW27+ddLVCN+OMzQ==" crossorigin="anonymous" referrerpolicy="no-referrer" />

    <style>
        .notosan {
            font-family: 'Noto Sans Thai', sans-serif;
        }

        .toast-notification {
            position: fixed;
            top: 1rem;
            left: 50%;
            transform: translateX(-50%);
            z-index: 9999;
            min-width: 300px;
            max-width: 90%;
            padding: 1rem 1.5rem;
            border-radius: 0.5rem;
            box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1), 0 2px 4px -1px rgba(0, 0, 0, 0.06);
            display: flex;
            align-items: center;
            justify-content: space-between;
            animation: slideIn 0.3s ease-out forwards;
            opacity: 0;
            margin-bottom: 0.5rem;
        }

        .toast-notification.success { background-color: #d1fae5; color: #065f46; border-left: 4px solid #10b981; }
        .toast-notification.error { background-color: #fee2e2; color: #991b1b; border-left: 4px solid #ef4444; }
        .toast-notification.warning { background-color: #fef3c7; color: #92400e; border-left: 4px solid #f59e0b; }
        .toast-notification.info { background-color: #dbeafe; color: #1e40af; border-left: 4px solid #3b82f6; }

        .toast-close {
            background: none;
            border: none;
            color: inherit;
            cursor: pointer;
            padding: 0.25rem;
            margin-left: 1rem;
            display: flex;
            align-items: center;
            justify-content: center;
            border-radius: 50%;
        }

        .toast-content { display: flex; align-items: center; gap: 0.75rem; flex: 1; }

        @keyframes slideIn {
            from { opacity: 0; transform: translate(-50%, -20px); }
            to { opacity: 1; transform: translate(-50%, 0); }
        }

        @keyframes slideOut {
            to { opacity: 0; transform: translate(-50%, 0); }
        }
    </style>
</head>

<body class="bg-slate-50 text-slate-800">

    <div class="min-h-screen flex">
        <!-- Sidebar -->
        <aside id="sidebar" class="hidden lg:flex flex-col w-64 bg-white border-r border-slate-200 h-screen sticky top-0 transition-all duration-300">
            <div class="flex items-center justify-left h-20 px-4 border-b border-slate-200">
                <img src="/img/logo.png" alt="<?= $config->appName ?>" class="h-10">
                <div class="w-px h-6 bg-slate-200"></div>
                <a href="/sysadmin" class="text-sm ml-2 font-bold text-slate-900 notosan">
                    <p>Platform Central</p>
                </a>
                <div class="flex items-center gap-2">
                    <button id="sidebar-close" type="button" class="lg:hidden p-2 text-slate-500 hover:text-slate-700">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path></svg>
                    </button>
                </div>
            </div>
            <nav class="flex-1 overflow-y-auto py-4">
                <ul class="space-y-1 px-3">
                    <li>
                        <a href="/sysadmin" class="flex items-center gap-3 px-3 py-2 text-sm font-medium text-slate-700 rounded-lg hover:bg-slate-100 notosan">
                            <i class="fas fa-gauge w-5 text-center text-slate-500"></i>
                            <?= $this->getDI()->get('locale')->t('sysadmin.nav.dashboard') ?>
                        </a>
                    </li>
                    <li>
                        <a href="/sysadmin/tenants" class="flex items-center gap-3 px-3 py-2 text-sm font-medium text-slate-700 rounded-lg hover:bg-slate-100 notosan">
                            <i class="fas fa-sitemap w-5 text-center text-slate-500"></i>
                            <?= $this->getDI()->get('locale')->t('sysadmin.nav.tenants') ?>
                        </a>
                    </li>
                    <li>
                        <a href="/sysadmin/notification-test" class="flex items-center gap-3 px-3 py-2 text-sm font-medium text-slate-700 rounded-lg hover:bg-slate-100 notosan">
                            <i class="fas fa-bell w-5 text-center text-slate-500"></i>
                            <?= $this->getDI()->get('locale')->t('sysadmin.nav.notification_test') ?>
                        </a>
                    </li>
                    <li>
                        <a href="/sysadmin/diagram" class="flex items-center gap-3 px-3 py-2 text-sm font-medium text-slate-700 rounded-lg hover:bg-slate-100 notosan">
                            <i class="fas fa-diagram-project w-5 text-center text-slate-500"></i>
                            <?= $this->getDI()->get('locale')->t('sysadmin.nav.diagram') ?>
                        </a>
                    </li>
                </ul>
            </nav>
        </aside>

        <div class="flex flex-col flex-1 min-w-0">
            <header class="bg-white border-b border-slate-200 sticky top-0 z-50">
            <nav class="px-4 flex justify-between items-center h-20">
                <div class="flex items-center gap-3">
                    <button id="sidebar-toggle" type="button" class="p-2 -ml-2 text-slate-500 hover:text-slate-700 lg:hidden">
                        <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 6h16M4 12h16M4 18h16"></path></svg>
                    </button>
                </div>

                <div class="flex items-center gap-5">
                    <ul class="hidden md:flex items-center gap-2">
                        <li>
                            <form id="languageSwitcherForm" action="/sysadmin/portal/set-language" method="POST">
                                <input type="hidden" name="language_code" id="languageCodeInput" value="<?= (empty($activeLanguage) ? ('th') : ($activeLanguage)) ?>">
                                <?php $activeLangCode = (empty($activeLanguage) ? ('th') : ($activeLanguage)); ?>
                                <div class="inline-flex items-center gap-1 px-1.5 py-1 rounded-lg bg-slate-100 border border-slate-200">
                                    <button type="button" aria-label="<?= $this->getDI()->get('locale')->t('layout.language.thai_default') ?>"
                                        onclick="document.getElementById('languageCodeInput').value='th';document.getElementById('languageSwitcherForm').submit()"
                                        class="px-2 py-0.5 rounded-md text-xs font-medium transition-colors notosan <?= ($activeLangCode == 'th' ? 'bg-blue-600 text-white' : 'text-slate-500 hover:bg-slate-200') ?>">
                                        ไทย
                                    </button>
                                    <button type="button" aria-label="<?= $this->getDI()->get('locale')->t('layout.language.english') ?>"
                                        onclick="document.getElementById('languageCodeInput').value='en';document.getElementById('languageSwitcherForm').submit()"
                                        class="px-2 py-0.5 rounded-md text-xs font-medium transition-colors <?= ($activeLangCode == 'en' ? 'bg-blue-600 text-white' : 'text-slate-500 hover:bg-slate-200') ?>">
                                        EN
                                    </button>
                                </div>
                            </form>
                        </li>
                    </ul>

                    <?php if ($user && $user->id > 0) { ?>
                    <div class="relative group">
                        <div class="flex items-center gap-2 focus:outline-none">
                            <div class="text-sm text-end cursor-pointer">
                                <p class="font-semibold text-slate-900 notosan"><?= $this->getDI()->get('locale')->t('header.welcome', ['name' => $user->name]) ?></p>
                                <div class="font-light text-slate-500"><?= $user->email ?></div>
                            </div>
                            <svg width="20px" height="20px" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                                <path fill-rule="evenodd" clip-rule="evenodd" d="M4.29289 8.29289C4.68342 7.90237 5.31658 7.90237 5.70711 8.29289L12 14.5858L18.2929 8.29289C18.6834 7.90237 19.3166 7.90237 19.7071 8.29289C20.0976 8.68342 20.0976 9.31658 19.7071 9.70711L12.7071 16.7071C12.3166 17.0976 11.6834 17.0976 11.2929 16.7071L4.29289 9.70711C3.90237 9.31658 3.90237 8.68342 4.29289 8.29289Z" fill="#000000"/>
                            </svg>
                        </div>
                        <div class="absolute right-0 w-48 bg-white rounded-md shadow-lg py-1 z-10 hidden group-hover:block">
                            <a href="/change-password" class="block px-4 py-2 text-sm text-slate-700 hover:bg-slate-100">
                                <i class="fas fa-cog mr-2"></i> <?= $this->getDI()->get('locale')->t('header.change_password') ?>
                            </a>
                            <a href="/sysadmin/login/logout" class="block px-4 py-2 text-sm text-slate-700 hover:bg-slate-100">
                                <i class="fas fa-sign-out-alt mr-2"></i> <?= $this->getDI()->get('locale')->t('header.logout') ?>
                            </a>
                        </div>
                    </div>
                    <?php } ?>
                </div>
            </nav>
        </header>

            <main class="flex-1">
                ";s:7:"content";N;i:1;s:8199:"
            </main>

            <footer class="bg-white border-t border-slate-200 mt-12">
            <div class="container mx-auto px-4 lg:px-8 py-6">
                <div class="text-sm text-slate-500 text-center">
                    &copy; <?= date('Y') ?> <?= $config->appName ?>. <?= $this->getDI()->get('locale')->t('footer.rights_reserved') ?>
                </div>
            </div>
            </footer>
        </div>
    </div>

    <div id="toast-container"
        class="fixed top-0 left-0 right-0 z-50 pointer-events-none flex flex-col items-center pt-4"></div>

    <div id="sysadmin-loading-indicator"
        class="hidden fixed bottom-4 right-4 z-50 pointer-events-none"
        role="status" aria-live="polite">
        <div class="flex items-center gap-3 rounded-full border border-slate-200 bg-white/95 px-4 py-2.5 shadow-lg">
            <i class="fas fa-circle-notch fa-spin text-blue-600" aria-hidden="true"></i>
            <span class="text-sm font-medium text-slate-700 notosan"><?= $this->getDI()->get('locale')->t('common.loading') ?></span>
        </div>
    </div>

    <script>
        (function () {
            const indicator = document.getElementById('sysadmin-loading-indicator');
            if (!indicator) return;

            let pendingCount = 0;

            const start = function () {
                pendingCount++;
                indicator.classList.remove('hidden');
            };

            const stop = function () {
                pendingCount = Math.max(0, pendingCount - 1);
                if (pendingCount === 0) indicator.classList.add('hidden');
            };

            const reset = function () {
                pendingCount = 0;
                indicator.classList.add('hidden');
            };

            window.SysAdminLoading = { start: start, stop: stop, reset: reset };

            if (window.fetch) {
                const nativeFetch = window.fetch.bind(window);
                window.fetch = function () {
                    start();
                    try {
                        return nativeFetch.apply(null, arguments).finally(stop);
                    } catch (error) {
                        stop();
                        throw error;
                    }
                };
            }

            const shouldSkipForm = function (form) {
                return (form.target || '').toLowerCase() === '_blank' || form.dataset.noLoading === 'true';
            };

            document.addEventListener('submit', function (event) {
                const form = event.target;
                if (!(form instanceof HTMLFormElement) || shouldSkipForm(form) || event.defaultPrevented) return;
                start();
            });

            const nativeSubmit = HTMLFormElement.prototype.submit;
            HTMLFormElement.prototype.submit = function () {
                if (!shouldSkipForm(this)) start();
                return nativeSubmit.call(this);
            };

            window.addEventListener('pageshow', function (event) {
                if (event.persisted) reset();
            });
        })();
    </script>

    <script>
        document.addEventListener('DOMContentLoaded', function () {
            const currentPath = window.location.pathname.replace(/\/+$/, '') || '/';
            document.querySelectorAll('#sidebar nav a[href]').forEach(function (link) {
                const linkPath = (link.getAttribute('href') || '').replace(/\/+$/, '') || '/';
                const active = linkPath === '/sysadmin' ? currentPath === '/sysadmin' : currentPath.startsWith(linkPath);
                if (!active) return;
                link.classList.remove('text-slate-700');
                link.classList.add('bg-blue-50', 'text-blue-700', 'font-semibold');
                const icon = link.querySelector('i');
                if (icon) {
                    icon.classList.remove('text-slate-500');
                    icon.classList.add('text-blue-600');
                }
            });

            const toastContainer = document.getElementById('toast-container');

            function createToast(message, type = 'info') {
                const toast = document.createElement('div');
                toast.className = `toast-notification ${type} pointer-events-auto`;

                let icon = '';
                switch (type) {
                    case 'success':
                        icon = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"></path></svg>';
                        break;
                    case 'error':
                        icon = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path></svg>';
                        break;
                    case 'warning':
                        icon = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"></path></svg>';
                        break;
                    default:
                        icon = '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"></path></svg>';
                }

                toast.innerHTML = `
            <div class="toast-content">
                ${icon}
                <span class="text-sm font-medium">${message}</span>
            </div>
            <button type="button" class="toast-close" aria-label="Close">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path></svg>
            </button>`;

                const timer = setTimeout(() => {
                    toast.style.animation = 'slideOut 0.3s ease-out forwards';
                    setTimeout(() => toast.remove(), 300);
                }, 5000);

                const closeButton = toast.querySelector('.toast-close');
                closeButton.addEventListener('click', () => {
                    clearTimeout(timer);
                    toast.style.animation = 'slideOut 0.3s ease-out forwards';
                    setTimeout(() => toast.remove(), 300);
                });

                return toast;
            }

        <?php
        $flashMessages = $this->flashSession->getMessages();
        if (!empty($flashMessages)):
            foreach($flashMessages as $type => $messages):
                $jsType = in_array($type, ['success', 'error', 'warning', 'info']) ? $type : 'info';
                foreach($messages as $message):
        ?>
            toastContainer.appendChild(createToast('<?= addslashes($message) ?>', '<?= $jsType ?>'));
        <?php
                endforeach;
            endforeach;
        endif;
        ?>

            const sidebar = document.getElementById('sidebar');
            const sidebarToggle = document.getElementById('sidebar-toggle');
            const sidebarClose = document.getElementById('sidebar-close');
            function toggleSidebar() {
                if (!sidebar) return;
                sidebar.classList.toggle('hidden');
                sidebar.classList.toggle('fixed');
                sidebar.classList.toggle('inset-y-0');
                sidebar.classList.toggle('left-0');
                sidebar.classList.toggle('z-40');
            }
            if (sidebarToggle) sidebarToggle.addEventListener('click', toggleSidebar);
            if (sidebarClose) sidebarClose.addEventListener('click', toggleSidebar);
        });
    </script>

</body>

</html>
";}