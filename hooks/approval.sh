#!/usr/bin/env bash
# Approval detector for inject.sh. Sourced; defines yc_is_approval. Bash 3.2, builtins only.
# A message approves iff it splits completely into known phrases (longest first) with at least
# one approval phrase. Any unknown word, any "?" and any unlisted emoji locks.
# Sets YC_PLAIN=1 when the message is just `go`, 2 when it is just /your-call:go.
# Lists are comma-delimited; commas never survive normalization, so ",$p," is an exact lookup.

# Bare nouns: approve only when nothing but YC_POLITE follows ("구현 그대로" = keep it as is).
YC_WEAK=',승인,진행,구현,구현 시작,코딩 시작,진행 시작,'
YC_POLITE=',부탁해,부탁해요,부탁드려요,부탁드립니다,부탁,'
YC_FILLER=',ok,okay,k,yes,yeah,yep,yup,sure,alright,sounds good,looks good,please,pls,plz,now,right now,you can,you may,feel free to,'
YC_FILLER+='네,넵,예,응,ㅇㅇ,오케이,오키,좋아,좋아요,좋습니다,그럼,이제,자,바로,지금,'
YC_FILLER+='kk,all right,just,그래,콜,오키도키,얼른,빨리,어서,당장,한번,'
YC_FILLER+='알겠어,알겠습니다,그래요,네네,넵넵,넹,웅,오케,응응,looks good to me,then,'
YC_FILLER+='thanks,thank you,thx,ty,고마워,고마워요,감사합니다,'
# Fillers that turn a neighbouring "start" into praise ("great start"), not an order.
YC_PRAISE=',good,great,perfect,cool,굿,완벽해,좋네요,좋네,좋다,looks great,sounds great,'
# Like praise, a comment when directly before a bare noun ("확인했어 구현" = I checked it).
YC_CHECKED=',확인했어,확인했습니다,'
# "As is": approves only together with a work verb; "그대로 가자" answers "change it or keep it?".
YC_ASIS=',그대로,이대로,'
YC_HEAD=',go,go go,gogo,gooo,go ahead,go for it,go ahead and implement,go ahead and implement it,go ahead and build it,'
YC_HEAD+='proceed,proceed with implementation,proceed with the implementation,proceed as planned,'
YC_HEAD+='implement,implement it,start,start implementing,start implementation,begin implementation,begin implementing,start coding,'
YC_HEAD+='write the code,code it,build it,do it,just do it,make it so,ship it,'
YC_HEAD+='lets go,lets gooo,lets do it,lets start,lets implement,lets implement it,lets build it,lets ship it,'
YC_HEAD+='approved,approve,i approve,lgtm,green light,'
YC_HEAD+='승인합니다,승인해,승인해요,승인해줘,승인요,승인 완료,승인할게,승인할게요,'
YC_HEAD+='만들어,만들어줘,만들어 줘,만들어주세요,만들어 주세요,만들자,'
YC_HEAD+='작성해,작성해줘,작성해 줘,작성해주세요,작성해 주세요,코드 작성해,코드 작성해줘,'
YC_HEAD+='적용해,적용해줘,적용해 줘,적용해주세요,적용해 주세요,코딩해,코딩해줘,'
YC_HEAD+='ㄱ,ㄱㄱ,고,고고,고고싱,ㄱㄱ싱,코딩 ㄱ,코딩ㄱ,코딩 ㄱㄱ,코딩 고,가자,가즈아,'
YC_HEAD+='go ahead and build,go and implement,go and build,lets do this,'
YC_HEAD+='begin,shipit,go ahead and start,start the implementation,lets begin,apply it,write it,'
YC_HEAD+='go 해,go 해줘,start 해줘,implement 해줘,고 해,'
YC_HEAD+='고고씽,가보자고,렛츠고,레츠고,가자가자,달려,달리자,승인함,시작해봐,'
YC_HEAD+='만들어라,만들어줘요,코드 짜줘,코드 짜 줘,착수해,착수해줘,착수해주세요,착수해 주세요,'
YC_HEAD+='개발 시작해,구현 들어가자,작성 부탁해,작성 부탁해요,적용 부탁해,적용 부탁드려요,'
YC_HEAD+='승인해주세요,승인해 주세요,승인 해줘,승인 해주세요,승인 해 주세요,코드 작성해주세요,코드 작성해 주세요,'
YC_HEAD+='start it,start building,go ahead and do it,lets proceed,lets get started,implement the plan,proceed with the plan,go ahead with the plan,'
for _s in '작업 진행' '작업 시작' '개발 진행' 진행 구현 시작 '구현 시작' '코딩 시작' '진행 시작'; do
  for _e in 해 해줘 '해 줘' 해줘요 '해 줘요' 해주라 '해 주라' 해주세요 '해 주세요' 해요 해라 하자 하시죠 합시다 합니다 하세요 해주십시오 '해 주십시오' \
    시켜 시켜줘 '시켜 줘' 시켜주세요 '시켜 주세요' 시켜라 ㄱ ㄱㄱ 고 고고 \
    '하시면 됩니다' '해주시면 됩니다' '해주시기 바랍니다' '해 주시기 바랍니다'; do
    YC_HEAD+="$_s$_e,$_s $_e,"
  done
done
unset _s _e

yc_is_approval() {
  YC_PLAIN=0
  local LC_ALL=C t="$1" p i prev="" slash=0 head=0 weak=0 asis=0 work=0
  local up=ABCDEFGHIJKLMNOPQRSTUVWXYZ lo=abcdefghijklmnopqrstuvwxyz
  # No approval is this long; skip normalizing pasted walls of text.
  [ ${#t} -le 300 ] || return 1
  if [[ $t == *[A-Z]* ]]; then for ((i = 0; i < 26; i++)); do t=${t//${up:i:1}/${lo:i:1}}; done; fi
  # full-width -> ASCII
  t=${t//ｇ/g}; t=${t//Ｇ/g}; t=${t//ｏ/o}; t=${t//Ｏ/o}; t=${t//？/\?}; t=${t//！/ }
  for p in '　' $'\r' $'\n' $'\t'; do t=${t//"$p"/ }; done
  [[ $t != *"?"* ]] || return 1
  while [[ $t == " "* ]]; do t=${t# }; done
  # The command approves only when nothing but decoration follows it.
  if [[ $t == /your-call:go* ]]; then slash=1; t=${t#/your-call:go}; fi

  t=${t//ㅇㅋ/ ok }   # before ㅋ is dropped as laughter
  for p in "'" '"' '`' '’' '‘' '“' '”'; do t=${t//"$p"/}; done
  # Toned thumbs-up before the plain one, which would leave the tone behind as an unknown word.
  for p in '👍🏻' '👍🏼' '👍🏽' '👍🏾' '👍🏿' '👍' '🙂' '😀' '😄' '😊' '😁' '🚀' '✅' '👌' '🔥' '💪' '🙏' '👏' '✨' '🎉' '😎' '🙌' ':-)' ':)' \
    $'\xef\xb8\x8f' 'ㅋ' 'ㅎ' '.' ',' '!' '~' ';' ':' '^'; do t=${t//"$p"/ }; done
  while [[ $t == *"  "* ]]; do t=${t//  / }; done
  while [[ $t == *ㄱㄱㄱ* ]]; do t=${t//ㄱㄱㄱ/ㄱㄱ}; done
  while [[ $t == *고고고* ]]; do t=${t//고고고/고고}; done
  while [[ $t == *즈아아* ]]; do t=${t//즈아아/즈아}; done
  while [[ $t == *goooo* ]]; do t=${t//goooo/gooo}; done
  while [[ $t == *gogogo* ]]; do t=${t//gogogo/gogo}; done
  t=${t# }; t=${t% }

  if [ $slash = 1 ]; then YC_PLAIN=2; [ -z "$t" ]; return; fi
  [ "$t" != go ] || YC_PLAIN=1

  while [ -n "$t" ]; do
    p=$t
    while :; do
      if [[ $YC_HEAD == *",$p,"* ]]; then
        [[ $p != start || $YC_PRAISE != *",$prev,"* ]] || return 1
        [[ $p != "do it" || $prev != "you can" ]] || return 1   # "you can do it" = cheering
        head=1; weak=0; break
      elif [[ $YC_WEAK == *",$p,"* ]]; then
        [[ $p == 승인 || ( $YC_PRAISE != *",$prev,"* && $YC_CHECKED != *",$prev,"* ) ]] || return 1
        head=1; weak=1; break
      elif [[ $YC_POLITE == *",$p,"* ]]; then break
      elif [[ $YC_FILLER$YC_PRAISE$YC_CHECKED$YC_ASIS == *",$p,"* ]]; then
        [ $weak = 0 ] || return 1
        if [ "$prev" = start ]; then case "$YC_PRAISE,좋아,좋아요,좋습니다,$p" in *",$p,"*|*" good"*) return 1 ;; esac; fi
        [[ $YC_ASIS != *",$p,"* ]] || asis=1
        break
      elif [[ $p == *" "* ]]; then p=${p% *}
      else return 1
      fi
    done
    case "$p" in *진행*|*구현*|*적용*|*작성*|*만들*|*코딩*|*시작*|*착수*|*승인*|*짜*) work=1 ;; esac
    prev=$p; t=${t#"$p"}; t=${t# }
  done
  [ $head = 1 ] && [ $asis -le $work ]
}
