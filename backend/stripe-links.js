window.CTS_STRIPE_LINKS={
'Registration':'https://buy.stripe.com/test_aFa14mboo8Ll1b05VYcIE00',
'Incorporation Essentials':'https://buy.stripe.com/test_8x2dR83VW9Pp7zo2JMcIE01',
'Compliance Plus':'https://buy.stripe.com/test_9B68wO500aTt4nc98acIE02',
'Accounting Starter':'https://buy.stripe.com/test_9B600i6441iT2f4ckmcIE03',
'Accounting Growth':'https://buy.stripe.com/test_3cI28qcss7Hhg5U4RUcIE04',
'Accounting Pro':'https://buy.stripe.com/test_6oU28qdwwgdNf1QckmcIE05',
'Registered address':'https://buy.stripe.com/test_7sYbJ09gg2mXdXMdoqcIE06'
};
document.addEventListener('click',e=>{const b=e.target.closest('[data-pick]');if(!b)return;const name=b.dataset.pick;const link=Object.entries(window.CTS_STRIPE_LINKS).find(([k])=>name.toLowerCase().includes(k.toLowerCase()));if(link){e.preventDefault();e.stopPropagation();window.open(link[1],'_blank')}},true);
