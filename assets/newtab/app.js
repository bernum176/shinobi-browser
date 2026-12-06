"use strict";

const clock = document.getElementById("clock");
const date = document.getElementById("date");
const input = document.getElementById("searchInput");

function updateTime() {
    const now = new Date();

    clock.textContent = now.toLocaleTimeString([], {
        hour: "2-digit",
        minute: "2-digit",
        hour12: false
    });

    date.textContent = now.toLocaleDateString([], {
        weekday: "long",
        day: "numeric",
        month: "long",
        year: "numeric"
    });
}

updateTime();
setInterval(updateTime, 1000);

document.getElementById("searchForm").addEventListener("submit", event => {
    event.preventDefault();

    const query = input.value.trim();
    if (!query) return;

    const looksLikeAddress =
        /^(https?:\/\/|localhost(:\d+)?([/]|$)|[\w-]+\.[a-z]{2,}([/:?#]|$))/i
        .test(query);

    const destination = looksLikeAddress
        ? (query.startsWith("http") ? query : "https://" + query)
        : "https://www.google.com/search?q=" + encodeURIComponent(query);

    window.location.href = destination;
});