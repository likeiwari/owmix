-- Run in Supabase SQL Editor after reviewing/updating the JSON catalogs.
insert into public.map_catalog(id,name_en,name_ru,mode,image_url,enabled)
select id,en,ru,mode,image,true from jsonb_to_recordset('[
 {"id":"kings-row","en":"King''s Row","ru":"Королевский путь","mode":"Hybrid","image":"/assets/maps/kings-row.jpg"},
 {"id":"rialto","en":"Rialto","ru":"Риальто","mode":"Escort","image":"/assets/maps/rialto.jpg"},
 {"id":"lijiang-tower","en":"Lijiang Tower","ru":"Башня Лицзян","mode":"Control","image":"/assets/maps/lijiang-tower.jpg"},
 {"id":"colosseo","en":"Colosseo","ru":"Колизей","mode":"Push","image":"/assets/maps/colosseo.jpg"},
 {"id":"midtown","en":"Midtown","ru":"Мидтаун","mode":"Hybrid","image":"/assets/maps/midtown.jpg"},
 {"id":"route-66","en":"Route 66","ru":"Трасса 66","mode":"Escort","image":"/assets/maps/route-66.jpg"}
]'::jsonb) as x(id text,en text,ru text,mode text,image text)
on conflict(id) do nothing;
insert into public.hero_catalog(id,name_en,name_ru,role,image_url,enabled)
select id,en,ru,role,'/assets/heroes/'||id||'.png',true from jsonb_to_recordset('[
 {"id":"dva","en":"D.Va","ru":"D.Va","role":"Tank"},{"id":"doomfist","en":"Doomfist","ru":"Кулак Смерти","role":"Tank"},
 {"id":"junker-queen","en":"Junker Queen","ru":"Королева Стервятников","role":"Tank"},{"id":"orisa","en":"Orisa","ru":"Ориса","role":"Tank"},
 {"id":"mauga","en":"Mauga","ru":"Мауга","role":"Tank"},{"id":"reinhardt","en":"Reinhardt","ru":"Райнхардт","role":"Tank"},
 {"id":"ashe","en":"Ashe","ru":"Эш","role":"Damage"},{"id":"cassidy","en":"Cassidy","ru":"Кэссиди","role":"Damage"},
 {"id":"echo","en":"Echo","ru":"Эхо","role":"Damage"},{"id":"genji","en":"Genji","ru":"Гэндзи","role":"Damage"},
 {"id":"tracer","en":"Tracer","ru":"Трейсер","role":"Damage"},{"id":"widowmaker","en":"Widowmaker","ru":"Роковая вдова","role":"Damage"},
 {"id":"ana","en":"Ana","ru":"Ана","role":"Support"},{"id":"kiriko","en":"Kiriko","ru":"Кирико","role":"Support"},
 {"id":"lucio","en":"Lúcio","ru":"Лусио","role":"Support"},{"id":"mercy","en":"Mercy","ru":"Ангел","role":"Support"},
 {"id":"moira","en":"Moira","ru":"Мойра","role":"Support"},{"id":"zenyatta","en":"Zenyatta","ru":"Дзенъятта","role":"Support"}
]'::jsonb) as x(id text,en text,ru text,role text)
on conflict(id) do nothing;
