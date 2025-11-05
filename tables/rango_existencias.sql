drop table rango_existencias cascade constraints;

create table pevisa.rango_existencias (
  id_rango    number(8),
  meses       number(4)    not null,
  descripcion varchar2(50) not null
)
  tablespace pevisad;


create unique index pevisa.idx_rango_existencias
  on pevisa.rango_existencias(id_rango) tablespace pevisax;


create or replace public synonym rango_existencias for pevisa.rango_existencias;


alter table pevisa.rango_existencias
  add (
    constraint pk_rango_existencias
      primary key (id_rango)
        using index pevisa.idx_rango_existencias
        enable validate
    );


grant delete, insert, select, update on pevisa.rango_existencias to sig_roles_invitado;
