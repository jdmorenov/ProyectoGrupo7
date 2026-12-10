(() => {
    const body = document.querySelector('#lines tbody');
    const add = document.querySelector('#addLine');
    if (!body || !add) return; function reindex() {
        [...body.rows].forEach((r, i) => [...r.querySelectorAll('input')].forEach(inp => {
            inp.name = inp.name.replace(/Lineas\[\d+\]/,
                `Lineas[${i}]`)
        }));
    } add.addEventListener('click',
        () => {
            const i = body.rows.length; const fields = [['Cantidad', '1', 'number'], ['Unidad', 'UND.', 'text'],
                ['Descripcion', '', 'text'],
                ['Medida', '', 'text'],
                ['Material', '', 'text'],
                ['Impresion', '', 'text'],
                ['Acabados', '', 'text'],
                ['PrecioUnitario', '0', 'number']];
            const tr = document.createElement('tr');
            fields.forEach(([n, v, t]) => {
                const td = document.createElement('td'), input = document.createElement('input');
                input.name = `Lineas[${i}].${n}`;
                input.value = v; input.type = t;
                input.className = 'form-control form-control-sm';
                if (t === 'number') {
                    input.step = n === 'Cantidad' ? '1' : '.01';
                    input.min = n === 'Cantidad' ? '1' : '0';
                }
                if (n === 'Descripcion' || n === 'Cantidad' || n === 'PrecioUnitario') input.required = true; td.append(input); tr.append(td)
            });
            const td = document.createElement('td'), b = document.createElement('button'); b.type = 'button'; b.className = 'btn btn-sm btn-outline-danger removeLine'; b.textContent = '×'; td.append(b); tr.append(td); body.append(tr)
        });
    body.addEventListener('click', e => { if (e.target.classList.contains('removeLine')) { if (body.rows.length > 1) e.target.closest('tr').remove(); reindex() } });
})();