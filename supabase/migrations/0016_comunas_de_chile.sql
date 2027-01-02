-- Todas las comunas de Chile (faltaban las de fuera de la ciudad de Santiago).
insert into comunas (country_code, region, name)
select 'CL', 'Arica y Parinacota', n from unnest(array['Arica','Camarones','Putre','General Lagos']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Tarapacá', n from unnest(array['Iquique','Alto Hospicio','Pozo Almonte','Camiña','Colchane','Huara','Pica']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Antofagasta', n from unnest(array['Antofagasta','Mejillones','Sierra Gorda','Taltal','Calama','Ollagüe','San Pedro de Atacama','Tocopilla','María Elena']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Atacama', n from unnest(array['Copiapó','Caldera','Tierra Amarilla','Chañaral','Diego de Almagro','Vallenar','Alto del Carmen','Freirina','Huasco']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Coquimbo', n from unnest(array['La Serena','Coquimbo','Andacollo','La Higuera','Paihuano','Vicuña','Illapel','Canela','Los Vilos','Salamanca','Ovalle','Combarbalá','Monte Patria','Punitaqui','Río Hurtado']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Valparaíso', n from unnest(array['Valparaíso','Casablanca','Concón','Juan Fernández','Puchuncaví','Quintero','Viña del Mar','Isla de Pascua','Los Andes','Calle Larga','Rinconada','San Esteban','La Ligua','Cabildo','Papudo','Petorca','Zapallar','Quillota','Calera','Hijuelas','La Cruz','Nogales','San Antonio','Algarrobo','Cartagena','El Quisco','El Tabo','Santo Domingo','San Felipe','Catemu','Llaillay','Panquehue','Putaendo','Santa María','Quilpué','Limache','Olmué','Villa Alemana']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'O''Higgins', n from unnest(array['Rancagua','Codegua','Coinco','Coltauco','Doñihue','Graneros','Las Cabras','Machalí','Malloa','Mostazal','Olivar','Peumo','Pichidegua','Quinta de Tilcoco','Rengo','Requínoa','San Vicente','Pichilemu','La Estrella','Litueche','Marchihue','Navidad','Paredones','San Fernando','Chépica','Chimbarongo','Lolol','Nancagua','Palmilla','Peralillo','Placilla','Pumanque','Santa Cruz']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Maule', n from unnest(array['Talca','Constitución','Curepto','Empedrado','Maule','Pelarco','Pencahue','Río Claro','San Clemente','San Rafael','Cauquenes','Chanco','Pelluhue','Curicó','Hualañé','Licantén','Molina','Rauco','Romeral','Sagrada Familia','Teno','Vichuquén','Linares','Colbún','Longaví','Parral','Retiro','San Javier','Villa Alegre','Yerbas Buenas']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Ñuble', n from unnest(array['Chillán','Bulnes','Chillán Viejo','El Carmen','Pemuco','Pinto','Quillón','San Ignacio','Yungay','Quirihue','Cobquecura','Coelemu','Ninhue','Portezuelo','Ránquil','Treguaco','San Carlos','Coihueco','Ñiquén','San Fabián','San Nicolás']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Biobío', n from unnest(array['Concepción','Coronel','Chiguayante','Florida','Hualqui','Lota','Penco','San Pedro de la Paz','Santa Juana','Talcahuano','Tomé','Hualpén','Lebu','Arauco','Cañete','Contulmo','Curanilahue','Los Álamos','Tirúa','Los Ángeles','Antuco','Cabrero','Laja','Mulchén','Nacimiento','Negrete','Quilaco','Quilleco','San Rosendo','Santa Bárbara','Tucapel','Yumbel','Alto Biobío']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'La Araucanía', n from unnest(array['Temuco','Carahue','Cunco','Curarrehue','Freire','Galvarino','Gorbea','Lautaro','Loncoche','Melipeuco','Nueva Imperial','Padre Las Casas','Perquenco','Pitrufquén','Pucón','Saavedra','Teodoro Schmidt','Toltén','Vilcún','Villarrica','Cholchol','Angol','Collipulli','Curacautín','Ercilla','Lonquimay','Los Sauces','Lumaco','Purén','Renaico','Traiguén','Victoria']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Los Ríos', n from unnest(array['Valdivia','Corral','Lanco','Los Lagos','Máfil','Mariquina','Paillaco','Panguipulli','La Unión','Futrono','Lago Ranco','Río Bueno']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Los Lagos', n from unnest(array['Puerto Montt','Calbuco','Cochamó','Fresia','Frutillar','Los Muermos','Llanquihue','Maullín','Puerto Varas','Castro','Ancud','Chonchi','Curaco de Vélez','Dalcahue','Puqueldón','Queilén','Quellón','Quemchi','Quinchao','Osorno','Puerto Octay','Purranque','Puyehue','Río Negro','San Juan de la Costa','San Pablo','Chaitén','Futaleufú','Hualaihué','Palena']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Aysén', n from unnest(array['Coyhaique','Lago Verde','Aysén','Cisnes','Guaitecas','Cochrane','O''Higgins','Tortel','Chile Chico','Río Ibáñez']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Magallanes', n from unnest(array['Punta Arenas','Laguna Blanca','Río Verde','San Gregorio','Cabo de Hornos','Antártica','Porvenir','Primavera','Timaukel','Natales','Torres del Paine']) as n
on conflict do nothing;
insert into comunas (country_code, region, name)
select 'CL', 'Metropolitana de Santiago', n from unnest(array['Colina','Lampa','Tiltil','Pirque','San José de Maipo','Buin','Calera de Tango','Paine','Melipilla','Alhué','Curacaví','María Pinto','San Pedro','Talagante','El Monte','Isla de Maipo','Padre Hurtado','Peñaflor']) as n
on conflict do nothing;
