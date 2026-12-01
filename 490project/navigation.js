document.addEventListener("DOMContentLoaded", function () {

    const menuToggle = document.getElementById("menuToggle");
    const navigation = document.getElementById("mainNavigation");

    if (!menuToggle || !navigation) {
        return;
    }

    function setMenu(open) {

        navigation.classList.toggle("is-open", open);
        menuToggle.classList.toggle("is-active", open);

        menuToggle.setAttribute("aria-expanded", String(open));

        menuToggle.setAttribute(
            "aria-label",
            open ? "Close navigation menu" : "Open navigation menu"
        );
    }

    menuToggle.addEventListener("click", function () {

        setMenu(!navigation.classList.contains("is-open"));

    });

    navigation.querySelectorAll("a").forEach(function (link) {

        link.addEventListener("click", function () {
            setMenu(false);
        });

    });

    document.addEventListener("keydown", function (event) {

        if (event.key === "Escape" &&
            navigation.classList.contains("is-open")) {

            setMenu(false);
            menuToggle.focus();

        }

    });

    window.matchMedia("(max-width: 768px)")
        .addEventListener("change", function () {
            setMenu(false);
        });

    document.documentElement.classList.add("menu-ready");

    setMenu(false);

});

