// Keep Salesforce date-only values on the same calendar day in every time zone.
const formatDate = value => new Date(value + 'T00:00:00Z').toLocaleDateString('en-GB', {
    day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC'
});

export function buildLeasePdf(JsPDF, lease) {
    const doc = new JsPDF({ unit: 'pt', format: 'a4', compress: true });
    const width = doc.internal.pageSize.getWidth();
    const margin = 46;
    const inner = width - margin * 2;
    const navy = '#15334b';
    const teal = '#116f68';
    doc.setProperties({ title: 'Lease Agreement ' + lease.number });
    let y;
    function page() {
        if (y) doc.addPage();
        doc.setFillColor(navy).rect(0, 0, width, 85, 'F');
        doc.setTextColor('#ffffff').setFont('helvetica', 'bold').setFontSize(24);
        doc.text('Lease Agreement', margin, 52);
        doc.setFontSize(12).text(lease.number, width - margin, 49, { align: 'right' });
        y = 120;
    }
    function heading(label) {
        if (y > 727) page();
        doc.setFont('helvetica', 'bold').setTextColor(teal).setFontSize(10);
        doc.text(label, margin, y);
        y += 21;
    }
    function paragraph(value) {
        doc.setFont('helvetica', 'normal').setTextColor(navy).setFontSize(12);
        for (const line of value.replace(/\r\n?/g, '\n').split('\n')) {
            if (/[^\x20-\x7e\u00a0-\u00ff]/.test(line)) {
                // Use browser fonts for scripts outside Helvetica's character set.
                drawUnicode(line);
                continue;
            }
            for (const part of doc.splitTextToSize(line, inner)) {
                if (y > 765) page();
                doc.setFont('helvetica', 'normal').setTextColor(navy).setFontSize(12);
                doc.text(part, margin, y);
                y += 18;
            }
        }
        y += 15;
    }
    function drawUnicode(line) {
        const canvas = document.createElement('canvas');
        canvas.width = Math.floor(inner * 3);
        canvas.height = 60;
        const ctx = canvas.getContext('2d');
        ctx.font = '36px sans-serif';
        ctx.fillStyle = navy;
        const draw = text => {
            if (y > 765) page();
            ctx.clearRect(0, 0, canvas.width, canvas.height);
            ctx.fillText(text, 0, 42);
            doc.addImage(canvas.toDataURL('image/png'), 'PNG', margin, y - 14, inner, 20);
            y += 20;
        };
        let row = '';
        for (const { segment } of new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(line)) {
            if (ctx.measureText(row + segment).width > canvas.width - 4) {
                draw(row);
                row = '';
            }
            row += segment;
        }
        if (row) draw(row);
    }
    page();
    heading('PROPERTY');
    paragraph(lease.property);
    heading('TENANT');
    paragraph(lease.tenant);
    heading('LEASE PERIOD');
    paragraph(formatDate(lease.start) + '  to  ' + formatDate(lease.end));
    heading('AGREED MONTHLY RENT');
    paragraph(lease.currency + ' ' + lease.rent.toLocaleString('en-IN', {
        minimumFractionDigits: 2, maximumFractionDigits: 2
    }));
    heading('TERMS');
    paragraph(lease.terms);
    const count = doc.getNumberOfPages();
    for (let i = 1; i <= count; i++) {
        doc.setPage(i);
        doc.setDrawColor('#cfdbdf').line(margin, 786, width - margin, 786);
        doc.setFont('helvetica', 'normal').setFontSize(9).setTextColor(navy);
        doc.text(lease.number, margin, 807);
        doc.text('Page ' + i + ' of ' + count, width - margin, 807, { align: 'right' });
    }
    return doc;
}
