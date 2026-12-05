(function() {
    const theme = localStorage.getItem('theme') || 'auto';
    const prefersDark = window.matchMedia('(prefers-color-scheme: dark)');

    function applyTheme(t) {
        if (t === 'auto') {
            document.documentElement.removeAttribute('data-theme');
        } else {
            document.documentElement.setAttribute('data-theme', t);
        }
        updateToggle(t);
    }

    function updateToggle(t) {
        const btn = document.getElementById('theme-toggle');
        if (!btn) return;
        
        if (t === 'dark' || (t === 'auto' && prefersDark.matches)) {
            btn.innerHTML = '🌙';
            btn.title = 'Switch to Light Mode';
        } else {
            btn.innerHTML = '☀️';
            btn.title = 'Switch to Dark Mode';
        }
    }

    // Initialize theme
    applyTheme(theme);

    // Watch for system changes if in auto mode
    prefersDark.addEventListener('change', () => {
        if (localStorage.getItem('theme') === 'auto' || !localStorage.getItem('theme')) {
            applyTheme('auto');
        }
    });

    // Wait for DOM to add click handler
    document.addEventListener('DOMContentLoaded', () => {
        const btn = document.getElementById('theme-toggle');
        if (btn) {
            btn.addEventListener('click', () => {
                let current = localStorage.getItem('theme') || 'auto';
                let next;
                
                // Cycle: auto -> dark -> light -> auto? 
                // Or just toggle: light <-> dark and have an 'auto' option?
                // Simple toggle is usually better for UX if auto is the default.
                
                if (current === 'auto') {
                    next = prefersDark.matches ? 'light' : 'dark';
                } else if (current === 'dark') {
                    next = 'light';
                } else {
                    next = 'dark';
                }
                
                localStorage.setItem('theme', next);
                applyTheme(next);
            });
            updateToggle(theme);
        }

        // --- Search/Filter Logic ---
        const searchInput = document.getElementById('search');
        if (searchInput) {
            const navLinks = document.querySelectorAll('.nav-link');
            const sections = document.querySelectorAll('.sidebar-section');

            searchInput.addEventListener('input', (e) => {
                const term = e.target.value.toLowerCase();
                
                // Track which sections contain visible links
                const activeSections = new Set();

                navLinks.forEach(link => {
                    const text = link.textContent.toLowerCase();
                    if (text.includes(term)) {
                        link.style.display = 'block';
                        // Find the parent details element if it exists
                        const section = link.closest('.sidebar-section');
                        if (section) activeSections.add(section);
                    } else {
                        link.style.display = 'none';
                    }
                });

                // Auto-expand sections that have matches, collapse others if searching
                sections.forEach(section => {
                    if (term === "") {
                        // Reset to original state (handled by Tcl generator classes, 
                        // but let's keep Widgets/Guides open by default)
                        // Actually, just leave them as they were.
                    } else if (activeSections.has(section)) {
                        section.open = true;
                    } else {
                        section.open = false;
                    }
                });
            });

            // Prevent Enter from reloading the page
            searchInput.addEventListener('keydown', (e) => {
                if (e.key === 'Enter') e.preventDefault();
            });
        }

        // --- Preserve Sidebar Scroll Position ---
        const aside = document.querySelector('aside');
        if (aside) {
            const savedScrollTop = sessionStorage.getItem('sidebar-scroll');
            if (savedScrollTop !== null) {
                aside.scrollTop = parseFloat(savedScrollTop);
            }
            window.addEventListener('beforeunload', () => {
                sessionStorage.setItem('sidebar-scroll', aside.scrollTop);
            });
        }

        // --- Smooth Anchor Scrolling ---
        document.querySelectorAll('a[href*="#"]').forEach(anchor => {
            anchor.addEventListener('click', function (e) {
                try {
                    const targetUrl = new URL(this.href);
                    const currentUrl = new URL(window.location.href);
                    
                    const isSamePage = targetUrl.origin === currentUrl.origin || 
                                       (targetUrl.protocol === 'file:' && currentUrl.protocol === 'file:');
                    
                    if (isSamePage && targetUrl.pathname === currentUrl.pathname) {
                        const hash = targetUrl.hash;
                        if (hash) {
                            // Escape special characters in CSS selector (e.g. colons, dots)
                            const safeSelector = CSS.escape(decodeURIComponent(hash.substring(1)));
                            const target = document.getElementById(decodeURIComponent(hash.substring(1))) || document.querySelector('#' + safeSelector);
                            if (target) {
                                e.preventDefault();
                                target.scrollIntoView({ behavior: 'smooth', block: 'start' });
                                history.pushState(null, null, hash);
                                console.log("Smooth scrolled to:", hash);
                            }
                        }
                    }
                } catch (err) {
                    console.error("Anchor click handler error:", err);
                }
            });
        });
    });
})();

