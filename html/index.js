var container         = document.getElementById('kxsRecycling');
var itemListContainer = document.getElementById('itemList');

var _nuiBase = (function() {
    var name = window.GetParentResourceName ? window.GetParentResourceName() : 'kxs-recycling';
    return 'https://' + name + '/';
})();

window.addEventListener('message', function(event) {
    var data = event.data;
    if (data.type === 'openMenu') {
        container.style.display = 'flex';
        setupItems(data.rewards);
    } else if (data.type === 'close') {
        closeMenu();
    }
});

function closeMenu() {
    container.style.display = 'none';
    fetchNUI('closemenu');
}

function fetchNUI(endpoint, data) {
    fetch(_nuiBase + endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data || {})
    }).catch(function(err) {
        console.error('[kxs-recycling] NUI fetch error [' + endpoint + ']:', err);
    });
}

function setupItems(rewards) {
    var fragment = document.createDocumentFragment();
    var imgBase  = 'nui://ox_inventory/web/images/';

    for (var i = 0; i < rewards.length; i++) {
        var reward = rewards[i];
        var card   = document.createElement('div');
        card.className       = 'kxs-card';
        card.dataset.item    = reward.item;

        card.innerHTML =
            '<div class="card-icon">' +
                '<img src="' + imgBase + reward.item + '.png" alt="' + reward.label + '" draggable="false" onerror="this.style.display=\'none\';this.nextElementSibling.style.display=\'flex\'">' +
                '<div class="card-icon-fallback"><i class="fa-solid fa-recycle"></i></div>' +
            '</div>' +
            '<div class="card-meta">' +
                '<div class="card-name">' + reward.label + '</div>' +
                '<div class="card-price">Trade boxes for <span>' + reward.min + '\u2013' + reward.max + '</span> each</div>' +
            '</div>' +
            '<div class="card-actions">' +
                '<button class="trade-btn" data-amount="1">Trade 1</button>' +
                '<button class="trade-btn" data-amount="10">Trade 10</button>' +
                '<button class="trade-btn" data-amount="100">Trade 100</button>' +
                '<button class="trade-btn sell-all-btn" data-amount="all">Sell All</button>' +
            '</div>';

        fragment.appendChild(card);
    }

    itemListContainer.innerHTML = '';
    itemListContainer.appendChild(fragment);
}

document.addEventListener('click', function(event) {
    var target = event.target;

    if (target.id === 'closeMenuButton' || target.closest('#closeMenuButton')) {
        closeMenu();
        return;
    }

    if (target.classList.contains('trade-btn')) {
        var card   = target.closest('.kxs-card');
        var item   = card ? card.dataset.item : null;
        var amount = target.dataset.amount;
        if (item && amount) {
            fetchNUI('trade', { item: item, amount: amount === 'all' ? -1 : parseInt(amount, 10) });
        }
        return;
    }
});

window.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') closeMenu();
});
