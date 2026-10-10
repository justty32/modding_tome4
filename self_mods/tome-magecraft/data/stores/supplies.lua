-- engine/Store.lua:102-114 supports guaranteed named stock via fixed.
newEntity{
 define_as='MAGECRAFT_SUPPLIES',name='魔術補給',display='2',color=colors.VIOLET,
 store={purse=30,nb_fill=0,empty_before_restock=false,fixed={
  {defined='MAGECRAFT_AMPLIFIER',id=true}, {defined='MAGECRAFT_ECONOMIZER',id=true},
  {defined='MAGECRAFT_STABILIZER',id=true},
  {defined='MAGECRAFT_OD_GEM',id=true}, {defined='MAGECRAFT_OD_GEM',id=true},
  {defined='MAGECRAFT_OD_GEM',id=true}, {defined='MAGECRAFT_CATALYST',id=true},
 }},
}
